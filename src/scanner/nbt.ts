import { gunzipSync, unzlibSync } from 'fflate';

export const TAG_END = 0;
export const TAG_BYTE = 1;
export const TAG_SHORT = 2;
export const TAG_INT = 3;
export const TAG_LONG = 4;
export const TAG_FLOAT = 5;
export const TAG_DOUBLE = 6;
export const TAG_BYTE_ARRAY = 7;
export const TAG_STRING = 8;
export const TAG_LIST = 9;
export const TAG_COMPOUND = 10;
export const TAG_INT_ARRAY = 11;
export const TAG_LONG_ARRAY = 12;

export type NbtCompound = { [key: string]: NbtValue };
export type NbtValue =
  | number
  | bigint
  | string
  | Uint8Array
  | Int32Array
  | BigInt64Array
  | NbtValue[]
  | NbtCompound;

export interface NbtParseOptions {
  maxDepth?: number;
  maxStringLength?: number;
  maxArrayLength?: number;
  skipNumericArrays?: boolean;
  namelessRoot?: boolean;
}

const DEFAULT_MAX_DEPTH = 128;
const DEFAULT_MAX_STRING = 65536;
const DEFAULT_MAX_ARRAY = 8_388_608;

const textDecoder = new TextDecoder('utf-8', { fatal: false });

class NbtReader {
  private readonly bytes: Uint8Array;
  private readonly view: DataView;
  private offset = 0;
  private readonly maxDepth: number;
  private readonly maxStringLength: number;
  private readonly maxArrayLength: number;
  private readonly skipNumericArrays: boolean;

  constructor(bytes: Uint8Array, options: NbtParseOptions = {}) {
    this.bytes = bytes;
    this.view = new DataView(bytes.buffer, bytes.byteOffset, bytes.byteLength);
    this.maxDepth = options.maxDepth ?? DEFAULT_MAX_DEPTH;
    this.maxStringLength = options.maxStringLength ?? DEFAULT_MAX_STRING;
    this.maxArrayLength = options.maxArrayLength ?? DEFAULT_MAX_ARRAY;
    this.skipNumericArrays = options.skipNumericArrays ?? true;
  }

  private ensure(count: number): void {
    if (count < 0 || this.offset + count > this.bytes.byteLength) {
      throw new Error(`NBT unexpected EOF at offset ${this.offset}, need ${count} bytes`);
    }
  }

  readByte(): number {
    this.ensure(1);
    const value = this.view.getInt8(this.offset);
    this.offset += 1;
    return value;
  }

  readUByte(): number {
    this.ensure(1);
    const value = this.bytes[this.offset];
    this.offset += 1;
    return value;
  }

  readShort(): number {
    this.ensure(2);
    const value = this.view.getInt16(this.offset, false);
    this.offset += 2;
    return value;
  }

  readUShort(): number {
    this.ensure(2);
    const value = this.view.getUint16(this.offset, false);
    this.offset += 2;
    return value;
  }

  readInt(): number {
    this.ensure(4);
    const value = this.view.getInt32(this.offset, false);
    this.offset += 4;
    return value;
  }

  readLong(): bigint {
    this.ensure(8);
    const value = this.view.getBigInt64(this.offset, false);
    this.offset += 8;
    return value;
  }

  readFloat(): number {
    this.ensure(4);
    const value = this.view.getFloat32(this.offset, false);
    this.offset += 4;
    return value;
  }

  readDouble(): number {
    this.ensure(8);
    const value = this.view.getFloat64(this.offset, false);
    this.offset += 8;
    return value;
  }

  readString(): string {
    const length = this.readUShort();
    if (length > this.maxStringLength) {
      throw new Error(`NBT string too large: ${length}`);
    }
    this.ensure(length);
    const slice = this.bytes.subarray(this.offset, this.offset + length);
    this.offset += length;
    return textDecoder.decode(slice);
  }

  readPayload(tagType: number, depth: number): NbtValue {
    if (depth > this.maxDepth) {
      throw new Error(`NBT nesting depth exceeded ${this.maxDepth}`);
    }
    switch (tagType) {
      case TAG_BYTE:
        return this.readByte();
      case TAG_SHORT:
        return this.readShort();
      case TAG_INT:
        return this.readInt();
      case TAG_LONG:
        return this.readLong();
      case TAG_FLOAT:
        return this.readFloat();
      case TAG_DOUBLE:
        return this.readDouble();
      case TAG_BYTE_ARRAY: {
        const len = this.readInt();
        if (len < 0 || len > this.maxArrayLength) {
          throw new Error(`Invalid NBT byte array length: ${len}`);
        }
        this.ensure(len);
        const start = this.offset;
        this.offset += len;
        return this.skipNumericArrays ? new Uint8Array(0) : this.bytes.slice(start, this.offset);
      }
      case TAG_STRING:
        return this.readString();
      case TAG_LIST: {
        const itemType = this.readUByte();
        const len = this.readInt();
        if (len < 0 || len > this.maxArrayLength) {
          throw new Error(`Invalid NBT list length: ${len}`);
        }
        if (len === 0 || itemType === TAG_END) {
          return [];
        }
        if (
          this.skipNumericArrays &&
          (itemType === TAG_BYTE ||
            itemType === TAG_SHORT ||
            itemType === TAG_INT ||
            itemType === TAG_LONG ||
            itemType === TAG_FLOAT ||
            itemType === TAG_DOUBLE)
        ) {
          const width =
            itemType === TAG_BYTE
              ? 1
              : itemType === TAG_SHORT
                ? 2
                : itemType === TAG_INT || itemType === TAG_FLOAT
                  ? 4
                  : 8;
          this.ensure(len * width);
          this.offset += len * width;
          return [];
        }
        const items: NbtValue[] = new Array(len);
        for (let i = 0; i < len; i += 1) {
          items[i] = this.readPayload(itemType, depth + 1);
        }
        return items;
      }
      case TAG_COMPOUND: {
        const obj: NbtCompound = Object.create(null);
        while (true) {
          const childType = this.readUByte();
          if (childType === TAG_END) {
            break;
          }
          const name = this.readString();
          obj[name] = this.readPayload(childType, depth + 1);
        }
        return obj;
      }
      case TAG_INT_ARRAY: {
        const len = this.readInt();
        if (len < 0 || len > this.maxArrayLength) {
          throw new Error(`Invalid NBT int array length: ${len}`);
        }
        const byteCount = len * 4;
        this.ensure(byteCount);
        if (this.skipNumericArrays) {
          this.offset += byteCount;
          return new Int32Array(0);
        }
        const out = new Int32Array(len);
        for (let i = 0; i < len; i += 1) {
          out[i] = this.view.getInt32(this.offset + i * 4, false);
        }
        this.offset += byteCount;
        return out;
      }
      case TAG_LONG_ARRAY: {
        const len = this.readInt();
        if (len < 0 || len > this.maxArrayLength) {
          throw new Error(`Invalid NBT long array length: ${len}`);
        }
        const byteCount = len * 8;
        this.ensure(byteCount);
        if (this.skipNumericArrays) {
          this.offset += byteCount;
          return new BigInt64Array(0);
        }
        const out = new BigInt64Array(len);
        for (let i = 0; i < len; i += 1) {
          out[i] = this.view.getBigInt64(this.offset + i * 8, false);
        }
        this.offset += byteCount;
        return out;
      }
      default:
        throw new Error(`Unknown NBT tag type: ${tagType} at offset ${this.offset - 1}`);
    }
  }

  readRoot(nameless = false): { name: string; value: NbtCompound } {
    const rootType = this.readUByte();
    if (rootType !== TAG_COMPOUND) {
      throw new Error(`Expected TAG_Compound root, got tag type ${rootType}`);
    }
    const name = nameless ? '' : this.readString();
    const value = this.readPayload(TAG_COMPOUND, 0) as NbtCompound;
    return { name, value };
  }
}

export function isGzip(bytes: Uint8Array): boolean {
  return bytes.length >= 2 && bytes[0] === 0x1f && bytes[1] === 0x8b;
}

export function isZlib(bytes: Uint8Array): boolean {
  if (bytes.length < 2) return false;
  const cmf = bytes[0];
  const flg = bytes[1];
  return (cmf & 0x0f) === 8 && (cmf >> 4) <= 7 && ((cmf << 8) | flg) % 31 === 0;
}

export function decompressAuto(bytes: Uint8Array): Uint8Array {
  if (isGzip(bytes)) {
    return gunzipSync(bytes);
  }
  if (isZlib(bytes)) {
    return unzlibSync(bytes);
  }
  return bytes;
}

export function parseNbtBytes(bytes: Uint8Array, options: NbtParseOptions = {}): NbtCompound {
  const raw = decompressAuto(bytes);
  const reader = new NbtReader(raw, options);
  return reader.readRoot(options.namelessRoot ?? false).value;
}

export function parseRawNbtCompound(bytes: Uint8Array, options: NbtParseOptions = {}): NbtCompound {
  const reader = new NbtReader(bytes, options);
  return reader.readRoot(options.namelessRoot ?? false).value;
}

export function asCompound(value: NbtValue | undefined): NbtCompound | undefined {
  if (value && typeof value === 'object' && !Array.isArray(value) && !(value instanceof Uint8Array) && !(value instanceof Int32Array) && !(value instanceof BigInt64Array)) {
    return value as NbtCompound;
  }
  return undefined;
}

export function asList(value: NbtValue | undefined): NbtValue[] | undefined {
  return Array.isArray(value) ? value : undefined;
}

export function asString(value: NbtValue | undefined): string | undefined {
  return typeof value === 'string' ? value : undefined;
}

export function asNumber(value: NbtValue | undefined): number | undefined {
  return typeof value === 'number' ? value : undefined;
}

export function walkNbtStrings(
  value: NbtValue | undefined,
  onString: (text: string, keyPath: string) => void,
  path = '',
  depth = 0
): void {
  if (value === undefined || value === null || depth > 64) return;
  if (typeof value === 'string') {
    onString(value, path);
    return;
  }
  if (Array.isArray(value)) {
    for (let i = 0; i < value.length; i += 1) {
      walkNbtStrings(value[i], onString, `${path}[]`, depth + 1);
    }
    return;
  }
  const comp = asCompound(value);
  if (comp) {
    for (const key of Object.keys(comp)) {
      onString(key, `${path}.${key}#key`);
      walkNbtStrings(comp[key], onString, path ? `${path}.${key}` : key, depth + 1);
    }
  }
}
