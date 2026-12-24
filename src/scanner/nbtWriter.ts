import {
  TAG_BYTE,
  TAG_BYTE_ARRAY,
  TAG_COMPOUND,
  TAG_END,
  TAG_INT,
  TAG_INT_ARRAY,
  TAG_LIST,
  TAG_LONG,
  TAG_LONG_ARRAY,
  TAG_SHORT,
  TAG_STRING,
} from './nbt';

const encoder = new TextEncoder();

class ByteBuilder {
  private chunks: Uint8Array[] = [];
  private total = 0;

  pushBytes(bytes: Uint8Array): void {
    this.chunks.push(bytes);
    this.total += bytes.byteLength;
  }

  pushU8(v: number): void {
    this.pushBytes(new Uint8Array([v & 0xff]));
  }

  pushU16(v: number): void {
    const b = new Uint8Array(2);
    new DataView(b.buffer).setUint16(0, v, false);
    this.pushBytes(b);
  }

  pushI16(v: number): void {
    const b = new Uint8Array(2);
    new DataView(b.buffer).setInt16(0, v, false);
    this.pushBytes(b);
  }

  pushI32(v: number): void {
    const b = new Uint8Array(4);
    new DataView(b.buffer).setInt32(0, v, false);
    this.pushBytes(b);
  }

  pushI64(v: bigint): void {
    const b = new Uint8Array(8);
    new DataView(b.buffer).setBigInt64(0, v, false);
    this.pushBytes(b);
  }

  pushString(str: string): void {
    const bytes = encoder.encode(str);
    this.pushU16(bytes.byteLength);
    this.pushBytes(bytes);
  }

  build(): Uint8Array {
    const out = new Uint8Array(this.total);
    let offset = 0;
    for (const chunk of this.chunks) {
      out.set(chunk, offset);
      offset += chunk.byteLength;
    }
    return out;
  }
}

export type WritableTag =
  | { type: 'byte'; value: number }
  | { type: 'short'; value: number }
  | { type: 'int'; value: number }
  | { type: 'long'; value: bigint }
  | { type: 'string'; value: string }
  | { type: 'byteArray'; value: Uint8Array }
  | { type: 'intArray'; value: Int32Array }
  | { type: 'longArray'; value: BigInt64Array }
  | { type: 'list'; itemType: WritableTag['type'] | 'end'; items: WritableTag[] }
  | { type: 'compound'; entries: Record<string, WritableTag> };

function tagId(type: WritableTag['type'] | 'end'): number {
  switch (type) {
    case 'end':
      return TAG_END;
    case 'byte':
      return TAG_BYTE;
    case 'short':
      return TAG_SHORT;
    case 'int':
      return TAG_INT;
    case 'long':
      return TAG_LONG;
    case 'byteArray':
      return TAG_BYTE_ARRAY;
    case 'string':
      return TAG_STRING;
    case 'list':
      return TAG_LIST;
    case 'compound':
      return TAG_COMPOUND;
    case 'intArray':
      return TAG_INT_ARRAY;
    case 'longArray':
      return TAG_LONG_ARRAY;
  }
}

function writePayload(b: ByteBuilder, tag: WritableTag): void {
  switch (tag.type) {
    case 'byte':
      b.pushU8(tag.value);
      return;
    case 'short':
      b.pushI16(tag.value);
      return;
    case 'int':
      b.pushI32(tag.value);
      return;
    case 'long':
      b.pushI64(tag.value);
      return;
    case 'string':
      b.pushString(tag.value);
      return;
    case 'byteArray':
      b.pushI32(tag.value.length);
      b.pushBytes(tag.value);
      return;
    case 'intArray':
      b.pushI32(tag.value.length);
      for (let i = 0; i < tag.value.length; i += 1) {
        b.pushI32(tag.value[i]);
      }
      return;
    case 'longArray':
      b.pushI32(tag.value.length);
      for (let i = 0; i < tag.value.length; i += 1) {
        b.pushI64(tag.value[i]);
      }
      return;
    case 'list':
      b.pushU8(tagId(tag.itemType));
      b.pushI32(tag.items.length);
      for (const item of tag.items) {
        writePayload(b, item);
      }
      return;
    case 'compound':
      for (const [key, value] of Object.entries(tag.entries)) {
        b.pushU8(tagId(value.type));
        b.pushString(key);
        writePayload(b, value);
      }
      b.pushU8(TAG_END);
      return;
  }
}

export function encodeNbtCompound(
  entries: Record<string, WritableTag>,
  rootName = ''
): Uint8Array {
  const b = new ByteBuilder();
  b.pushU8(TAG_COMPOUND);
  b.pushString(rootName);
  writePayload(b, { type: 'compound', entries });
  return b.build();
}

export const nbt = {
  byte: (value: number): WritableTag => ({ type: 'byte', value }),
  short: (value: number): WritableTag => ({ type: 'short', value }),
  int: (value: number): WritableTag => ({ type: 'int', value }),
  long: (value: bigint): WritableTag => ({ type: 'long', value }),
  str: (value: string): WritableTag => ({ type: 'string', value }),
  longArray: (value: BigInt64Array): WritableTag => ({ type: 'longArray', value }),
  compound: (entries: Record<string, WritableTag>): WritableTag => ({ type: 'compound', entries }),
  list: (itemType: WritableTag['type'] | 'end', items: WritableTag[]): WritableTag => ({
    type: 'list',
    itemType,
    items,
  }),
};
