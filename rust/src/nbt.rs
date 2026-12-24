use std::collections::HashMap;

#[derive(Debug, Clone)]
pub enum Tag {
    End,
    Byte(i8),
    Short(i16),
    Int(i32),
    Long(i64),
    Float,
    Double,
    ByteArrayLen,
    String(String),
    List(Vec<Tag>),
    Compound(HashMap<String, Tag>),
    IntArrayLen,
    LongArrayLen,
}

struct Cursor<'a> {
    data: &'a [u8],
    pos: usize,
}

impl<'a> Cursor<'a> {
    fn new(data: &'a [u8]) -> Self {
        Self { data, pos: 0 }
    }

    fn read_u8(&mut self) -> Option<u8> {
        let b = *self.data.get(self.pos)?;
        self.pos += 1;
        Some(b)
    }

    fn read_i16(&mut self) -> Option<i16> {
        let s = self.data.get(self.pos..self.pos + 2)?;
        self.pos += 2;
        Some(i16::from_be_bytes([s[0], s[1]]))
    }

    fn read_i32(&mut self) -> Option<i32> {
        let s = self.data.get(self.pos..self.pos + 4)?;
        self.pos += 4;
        Some(i32::from_be_bytes([s[0], s[1], s[2], s[3]]))
    }

    fn read_i64(&mut self) -> Option<i64> {
        let s = self.data.get(self.pos..self.pos + 8)?;
        self.pos += 8;
        Some(i64::from_be_bytes([
            s[0], s[1], s[2], s[3], s[4], s[5], s[6], s[7],
        ]))
    }

    fn skip(&mut self, len: usize) -> Option<()> {
        let next = self.pos.checked_add(len)?;
        if next > self.data.len() {
            return None;
        }
        self.pos = next;
        Some(())
    }

    fn skip_string(&mut self) -> Option<()> {
        let len = self.read_i16()? as u16 as usize;
        self.skip(len)
    }

    fn read_string_range(&mut self) -> Option<(usize, usize)> {
        let len = self.read_i16()? as u16 as usize;
        let start = self.pos;
        let end = start.checked_add(len)?;
        if end > self.data.len() {
            return None;
        }
        self.pos = end;
        Some((start, end))
    }

    fn read_string(&mut self) -> Option<String> {
        let (start, end) = self.read_string_range()?;
        Some(String::from_utf8_lossy(&self.data[start..end]).into_owned())
    }

    fn skip_payload(&mut self, tag_id: u8, depth: usize) -> Option<()> {
        if depth > 64 {
            return None;
        }
        match tag_id {
            0 => Some(()),
            1 => self.skip(1),
            2 => self.skip(2),
            3 | 5 => self.skip(4),
            4 | 6 => self.skip(8),
            7 => {
                let len = self.read_i32()?;
                if len < 0 {
                    return None;
                }
                self.skip(len as usize)
            }
            8 => self.skip_string(),
            9 => {
                let elem_type = self.read_u8()?;
                let len = self.read_i32()?;
                if len < 0 || len > 500_000 {
                    return None;
                }
                let count = len as usize;
                match elem_type {
                    0 => Some(()),
                    1 => self.skip(count),
                    2 => self.skip(count.checked_mul(2)?),
                    3 | 5 => self.skip(count.checked_mul(4)?),
                    4 | 6 => self.skip(count.checked_mul(8)?),
                    _ => {
                        for _ in 0..count {
                            self.skip_payload(elem_type, depth + 1)?;
                        }
                        Some(())
                    }
                }
            }
            10 => loop {
                let id = self.read_u8()?;
                if id == 0 {
                    return Some(());
                }
                self.skip_string()?;
                self.skip_payload(id, depth + 1)?;
            },
            11 => {
                let len = self.read_i32()?;
                if len < 0 {
                    return None;
                }
                self.skip((len as usize).checked_mul(4)?)
            }
            12 => {
                let len = self.read_i32()?;
                if len < 0 {
                    return None;
                }
                self.skip((len as usize).checked_mul(8)?)
            }
            _ => None,
        }
    }

    fn read_payload(&mut self, tag_id: u8, depth: usize, skip_scalars: bool) -> Option<Tag> {
        if depth > 64 {
            return None;
        }
        match tag_id {
            0 => Some(Tag::End),
            1 => {
                let b = self.read_u8()? as i8;
                Some(if skip_scalars { Tag::End } else { Tag::Byte(b) })
            }
            2 => {
                let s = self.read_i16()?;
                Some(if skip_scalars { Tag::End } else { Tag::Short(s) })
            }
            3 => {
                let v = self.read_i32()?;
                Some(if skip_scalars { Tag::End } else { Tag::Int(v) })
            }
            4 => {
                let v = self.read_i64()?;
                Some(if skip_scalars { Tag::End } else { Tag::Long(v) })
            }
            5 => {
                let _ = self.read_i32()?;
                Some(Tag::Float)
            }
            6 => {
                let _ = self.read_i64()?;
                Some(Tag::Double)
            }
            7 => {
                let len = self.read_i32()?;
                if len < 0 {
                    return None;
                }
                self.skip(len as usize)?;
                Some(Tag::ByteArrayLen)
            }
            8 => Some(Tag::String(self.read_string()?)),
            9 => {
                let elem_type = self.read_u8()?;
                let len = self.read_i32()?;
                if len < 0 || len > 500_000 {
                    return None;
                }
                let count = len as usize;
                match elem_type {
                    0 => Some(Tag::List(Vec::new())),
                    1 => {
                        self.skip(count)?;
                        Some(Tag::List(Vec::new()))
                    }
                    2 => {
                        self.skip(count.checked_mul(2)?)?;
                        Some(Tag::List(Vec::new()))
                    }
                    3 | 5 => {
                        self.skip(count.checked_mul(4)?)?;
                        Some(Tag::List(Vec::new()))
                    }
                    4 | 6 => {
                        self.skip(count.checked_mul(8)?)?;
                        Some(Tag::List(Vec::new()))
                    }
                    7 | 11 | 12 => {
                        for _ in 0..count {
                            self.skip_payload(elem_type, depth + 1)?;
                        }
                        Some(Tag::List(Vec::new()))
                    }
                    _ => {
                        let mut items = Vec::with_capacity(count.min(32));
                        for _ in 0..count {
                            let item = self.read_payload(elem_type, depth + 1, skip_scalars)?;
                            if !matches!(item, Tag::End) && !matches!(item, Tag::List(ref l) if l.is_empty()) {
                                items.push(item);
                            }
                        }
                        Some(Tag::List(items))
                    }
                }
            }
            10 => {
                let mut map = HashMap::new();
                loop {
                    let id = self.read_u8()?;
                    if id == 0 {
                        break;
                    }
                    if skip_scalars && matches!(id, 1..=7 | 11 | 12) {
                        self.skip_string()?;
                        self.skip_payload(id, depth + 1)?;
                        continue;
                    }
                    let (ks, ke) = self.read_string_range()?;
                    let val = self.read_payload(id, depth + 1, skip_scalars)?;
                    let skip = matches!(
                        val,
                        Tag::End
                            | Tag::Float
                            | Tag::Double
                            | Tag::ByteArrayLen
                            | Tag::IntArrayLen
                            | Tag::LongArrayLen
                    ) || matches!(val, Tag::List(ref l) if l.is_empty());
                    if !skip {
                        let name = String::from_utf8_lossy(&self.data[ks..ke]).into_owned();
                        map.insert(name, val);
                    }
                }
                Some(Tag::Compound(map))
            }
            11 => {
                let len = self.read_i32()?;
                if len < 0 {
                    return None;
                }
                self.skip((len as usize).checked_mul(4)?)?;
                Some(Tag::IntArrayLen)
            }
            12 => {
                let len = self.read_i32()?;
                if len < 0 {
                    return None;
                }
                self.skip((len as usize).checked_mul(8)?)?;
                Some(Tag::LongArrayLen)
            }
            _ => None,
        }
    }
}

pub fn parse_nbt(data: &[u8]) -> Option<Tag> {
    let mut c = Cursor::new(data);
    let root_id = c.read_u8()?;
    if root_id == 0 {
        return Some(Tag::End);
    }
    let _name = c.skip_string()?;
    c.read_payload(root_id, 0, false)
}

pub fn parse_nbt_strings(data: &[u8]) -> Option<Tag> {
    let mut c = Cursor::new(data);
    let root_id = c.read_u8()?;
    if root_id == 0 {
        return Some(Tag::End);
    }
    let _name = c.skip_string()?;
    c.read_payload(root_id, 0, true)
}

impl Tag {
    pub fn as_compound(&self) -> Option<&HashMap<String, Tag>> {
        match self {
            Tag::Compound(m) => Some(m),
            _ => None,
        }
    }

    pub fn as_list(&self) -> Option<&[Tag]> {
        match self {
            Tag::List(l) => Some(l.as_slice()),
            _ => None,
        }
    }

    pub fn as_str(&self) -> Option<&str> {
        match self {
            Tag::String(s) => Some(s.as_str()),
            _ => None,
        }
    }

    pub fn as_i64(&self) -> Option<i64> {
        match self {
            Tag::Byte(v) => Some(*v as i64),
            Tag::Short(v) => Some(*v as i64),
            Tag::Int(v) => Some(*v as i64),
            Tag::Long(v) => Some(*v),
            _ => None,
        }
    }

    pub fn get(&self, key: &str) -> Option<&Tag> {
        self.as_compound()?.get(key)
    }
}
