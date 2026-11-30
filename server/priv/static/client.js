// build/dev/javascript/prelude.mjs
class CustomType {
  withFields(fields) {
    let properties = Object.keys(this).map((label) => (label in fields) ? fields[label] : this[label]);
    return new this.constructor(...properties);
  }
}

class List {
  static fromArray(array, tail) {
    return toList(array, tail);
  }
  [Symbol.iterator]() {
    return new ListIterator(this);
  }
  toArray() {
    return [...this];
  }
  atLeastLength(desired) {
    let current = this;
    while (desired-- > 0 && current)
      current = current.tail;
    return current !== undefined;
  }
  hasLength(desired) {
    let current = this;
    while (desired-- > 0 && current)
      current = current.tail;
    return desired === -1 && current instanceof Empty;
  }
  countLength() {
    let current = this;
    let length = 0;
    while (current) {
      current = current.tail;
      length++;
    }
    return length - 1;
  }
}
function prepend(element, tail) {
  return new NonEmpty(element, tail);
}
function toList(elements, tail) {
  let t = tail || List$Empty$const;
  for (let i = elements.length - 1;i >= 0; --i) {
    t = new NonEmpty(elements[i], t);
  }
  return t;
}

class ListIterator {
  #current;
  constructor(current) {
    this.#current = current;
  }
  next() {
    if (this.#current instanceof Empty) {
      return { done: true };
    } else {
      let { head, tail } = this.#current;
      this.#current = tail;
      return { value: head, done: false };
    }
  }
}

class Empty extends List {
}
var List$Empty$const = new Empty;
var List$Empty = () => List$Empty$const;
var List$isEmpty = (value) => value instanceof Empty;

class NonEmpty extends List {
  constructor(head, tail) {
    super();
    this.head = head;
    this.tail = tail;
  }
}
var List$NonEmpty = (head, tail) => new NonEmpty(head, tail);
var List$isNonEmpty = (value) => value instanceof NonEmpty;
var List$NonEmpty$first = (value) => value.head;
var List$NonEmpty$rest = (value) => value.tail;

class BitArray {
  bitSize;
  byteSize;
  bitOffset;
  rawBuffer;
  constructor(buffer, bitSize, bitOffset) {
    if (!(buffer instanceof Uint8Array)) {
      throw globalThis.Error("BitArray can only be constructed from a Uint8Array");
    }
    this.bitSize = bitSize ?? buffer.length * 8;
    this.byteSize = Math.trunc((this.bitSize + 7) / 8);
    this.bitOffset = bitOffset ?? 0;
    if (this.bitSize < 0) {
      throw globalThis.Error(`BitArray bit size is invalid: ${this.bitSize}`);
    }
    if (this.bitOffset < 0 || this.bitOffset > 7) {
      throw globalThis.Error(`BitArray bit offset is invalid: ${this.bitOffset}`);
    }
    if (buffer.length !== Math.trunc((this.bitOffset + this.bitSize + 7) / 8)) {
      throw globalThis.Error("BitArray buffer length is invalid");
    }
    this.rawBuffer = buffer;
  }
  byteAt(index) {
    if (index < 0 || index >= this.byteSize) {
      return;
    }
    return bitArrayByteAt(this.rawBuffer, this.bitOffset, index);
  }
  equals(other) {
    if (this.bitSize !== other.bitSize) {
      return false;
    }
    const wholeByteCount = Math.trunc(this.bitSize / 8);
    if (this.bitOffset === 0 && other.bitOffset === 0) {
      for (let i = 0;i < wholeByteCount; i++) {
        if (this.rawBuffer[i] !== other.rawBuffer[i]) {
          return false;
        }
      }
      const trailingBitsCount = this.bitSize % 8;
      if (trailingBitsCount) {
        const unusedLowBitCount = 8 - trailingBitsCount;
        if (this.rawBuffer[wholeByteCount] >> unusedLowBitCount !== other.rawBuffer[wholeByteCount] >> unusedLowBitCount) {
          return false;
        }
      }
    } else {
      for (let i = 0;i < wholeByteCount; i++) {
        const a = bitArrayByteAt(this.rawBuffer, this.bitOffset, i);
        const b = bitArrayByteAt(other.rawBuffer, other.bitOffset, i);
        if (a !== b) {
          return false;
        }
      }
      const trailingBitsCount = this.bitSize % 8;
      if (trailingBitsCount) {
        const a = bitArrayByteAt(this.rawBuffer, this.bitOffset, wholeByteCount);
        const b = bitArrayByteAt(other.rawBuffer, other.bitOffset, wholeByteCount);
        const unusedLowBitCount = 8 - trailingBitsCount;
        if (a >> unusedLowBitCount !== b >> unusedLowBitCount) {
          return false;
        }
      }
    }
    return true;
  }
  get buffer() {
    if (this.bitOffset !== 0 || this.bitSize % 8 !== 0) {
      throw new globalThis.Error("BitArray.buffer does not support unaligned bit arrays");
    }
    return this.rawBuffer;
  }
  get length() {
    if (this.bitOffset !== 0 || this.bitSize % 8 !== 0) {
      throw new globalThis.Error("BitArray.length does not support unaligned bit arrays");
    }
    return this.rawBuffer.length;
  }
}
function bitArrayByteAt(buffer, bitOffset, index) {
  if (bitOffset === 0) {
    return buffer[index] ?? 0;
  } else {
    const a = buffer[index] << bitOffset & 255;
    const b = buffer[index + 1] >> 8 - bitOffset;
    return a | b;
  }
}

class UtfCodepoint {
  constructor(value) {
    this.value = value;
  }
}
class Result extends CustomType {
  static isResult(data2) {
    return data2 instanceof Result;
  }
}

class Ok2 extends Result {
  constructor(value) {
    super();
    this[0] = value;
  }
  isOk() {
    return true;
  }
}
var Result$Ok = (value) => new Ok2(value);
var Result$isOk = (value) => value instanceof Ok2;
var Result$Ok$0 = (value) => value[0];

class Error2 extends Result {
  constructor(detail) {
    super();
    this[0] = detail;
  }
  isOk() {
    return false;
  }
}
var Result$Error = (detail) => new Error2(detail);
var Result$isError = (value) => value instanceof Error2;
function isEqual(x, y) {
  let values = [x, y];
  while (values.length) {
    let a = values.pop();
    let b = values.pop();
    if (a === b)
      continue;
    if (!isObject(a) || !isObject(b))
      return false;
    let unequal = !structurallyCompatibleObjects(a, b) || unequalDates(a, b) || unequalBuffers(a, b) || unequalArrays(a, b) || unequalMaps(a, b) || unequalSets(a, b) || unequalRegExps(a, b);
    if (unequal)
      return false;
    const proto = Object.getPrototypeOf(a);
    if (proto !== null && typeof proto.equals === "function") {
      try {
        if (a.equals(b))
          continue;
        else
          return false;
      } catch {}
    }
    let [keys, get] = getters(a);
    const ka = keys(a);
    const kb = keys(b);
    if (ka.length !== kb.length)
      return false;
    for (let k of ka) {
      values.push(get(a, k), get(b, k));
    }
  }
  return true;
}
function getters(object) {
  if (object instanceof Map) {
    return [(x) => x.keys(), (x, y) => x.get(y)];
  } else {
    let extra = object instanceof globalThis.Error ? ["message"] : [];
    return [(x) => [...extra, ...Object.keys(x)], (x, y) => x[y]];
  }
}
function unequalDates(a, b) {
  return a instanceof Date && (a > b || a < b);
}
function unequalBuffers(a, b) {
  return !(a instanceof BitArray) && a.buffer instanceof ArrayBuffer && a.BYTES_PER_ELEMENT && !(a.byteLength === b.byteLength && a.every((n, i) => n === b[i]));
}
function unequalArrays(a, b) {
  return Array.isArray(a) && a.length !== b.length;
}
function unequalMaps(a, b) {
  return a instanceof Map && a.size !== b.size;
}
function unequalSets(a, b) {
  return a instanceof Set && (a.size != b.size || [...a].some((e) => !b.has(e)));
}
function unequalRegExps(a, b) {
  return a instanceof RegExp && (a.source !== b.source || a.flags !== b.flags);
}
function isObject(a) {
  return typeof a === "object" && a !== null;
}
function structurallyCompatibleObjects(a, b) {
  if (typeof a !== "object" && typeof b !== "object" && (!a || !b))
    return false;
  let nonstructural = [Promise, WeakSet, WeakMap, Function];
  if (nonstructural.some((c) => a instanceof c))
    return false;
  return a.constructor === b.constructor;
}
function remainderInt(a, b) {
  if (b === 0) {
    return 0;
  } else {
    return a % b;
  }
}
function divideInt(a, b) {
  return Math.trunc(divideFloat(a, b));
}
function divideFloat(a, b) {
  if (b === 0) {
    return 0;
  } else {
    return a / b;
  }
}
function makeError(variant, file, module, line, fn, message, extra) {
  let error = new globalThis.Error(message);
  error.gleam_error = variant;
  error.file = file;
  error.module = module;
  error.line = line;
  error.function = fn;
  error.fn = fn;
  for (let k in extra)
    error[k] = extra[k];
  return error;
}
// build/dev/javascript/gleam_stdlib/dict.mjs
var referenceMap = /* @__PURE__ */ new WeakMap;
var tempDataView = /* @__PURE__ */ new DataView(/* @__PURE__ */ new ArrayBuffer(8));
var referenceUID = 0;
function hashByReference(o) {
  const known = referenceMap.get(o);
  if (known !== undefined) {
    return known;
  }
  const hash = referenceUID++;
  if (referenceUID === 2147483647) {
    referenceUID = 0;
  }
  referenceMap.set(o, hash);
  return hash;
}
function hashMerge(a, b) {
  return a ^ b + 2654435769 + (a << 6) + (a >> 2) | 0;
}
function hashString(s) {
  let hash = 0;
  const len = s.length;
  for (let i = 0;i < len; i++) {
    hash = Math.imul(31, hash) + s.charCodeAt(i) | 0;
  }
  return hash;
}
function hashNumber(n) {
  tempDataView.setFloat64(0, n);
  const i = tempDataView.getInt32(0);
  const j = tempDataView.getInt32(4);
  return Math.imul(73244475, i >> 16 ^ i) ^ j;
}
function hashBigInt(n) {
  return hashString(n.toString());
}
function hashObject(o) {
  const proto = Object.getPrototypeOf(o);
  if (proto !== null && typeof proto.hashCode === "function") {
    try {
      const code = o.hashCode(o);
      if (typeof code === "number") {
        return code;
      }
    } catch {}
  }
  if (o instanceof Promise || o instanceof WeakSet || o instanceof WeakMap) {
    return hashByReference(o);
  }
  if (o instanceof Date) {
    return hashNumber(o.getTime());
  }
  let h = 0;
  if (o instanceof ArrayBuffer) {
    o = new Uint8Array(o);
  }
  if (Array.isArray(o) || o instanceof Uint8Array) {
    for (let i = 0;i < o.length; i++) {
      h = Math.imul(31, h) + getHash(o[i]) | 0;
    }
  } else if (o instanceof Set) {
    o.forEach((v) => {
      h = h + getHash(v) | 0;
    });
  } else if (o instanceof Map) {
    o.forEach((v, k) => {
      h = h + hashMerge(getHash(v), getHash(k)) | 0;
    });
  } else {
    const keys = Object.keys(o);
    for (let i = 0;i < keys.length; i++) {
      const k = keys[i];
      const v = o[k];
      h = h + hashMerge(getHash(v), hashString(k)) | 0;
    }
  }
  return h;
}
function getHash(u) {
  if (u === null)
    return 1108378658;
  if (u === undefined)
    return 1108378659;
  if (u === true)
    return 1108378657;
  if (u === false)
    return 1108378656;
  switch (typeof u) {
    case "number":
      return hashNumber(u);
    case "string":
      return hashString(u);
    case "bigint":
      return hashBigInt(u);
    case "object":
      return hashObject(u);
    case "symbol":
      return hashByReference(u);
    case "function":
      return hashByReference(u);
    default:
      return 0;
  }
}

class Dict {
  constructor(size, root) {
    this.size = size;
    this.root = root;
  }
}
var bits = 5;
var mask = (1 << bits) - 1;
var noElementMarker = Symbol();
var generationKey = Symbol();
var emptyNode = /* @__PURE__ */ newNode(0);
var emptyDict = /* @__PURE__ */ new Dict(0, emptyNode);
var errorNil = /* @__PURE__ */ Result$Error(undefined);
function makeNode(generation, datamap, nodemap, data2) {
  return {
    datamap,
    nodemap,
    data: data2,
    [generationKey]: generation
  };
}
function newNode(generation) {
  return makeNode(generation, 0, 0, []);
}
function copyNode(node, generation) {
  if (node[generationKey] === generation) {
    return node;
  }
  const newData = node.data.slice(0);
  return makeNode(generation, node.datamap, node.nodemap, newData);
}
function copyAndSet(node, generation, idx, val) {
  if (node.data[idx] === val) {
    return node;
  }
  node = copyNode(node, generation);
  node.data[idx] = val;
  return node;
}
function copyAndInsertPair(node, generation, bit, idx, key, val) {
  const data2 = node.data;
  const length = data2.length;
  const newData = new Array(length + 2);
  let readIndex = 0;
  let writeIndex = 0;
  while (readIndex < idx)
    newData[writeIndex++] = data2[readIndex++];
  newData[writeIndex++] = key;
  newData[writeIndex++] = val;
  while (readIndex < length)
    newData[writeIndex++] = data2[readIndex++];
  return makeNode(generation, node.datamap | bit, node.nodemap, newData);
}
function make() {
  return emptyDict;
}
function get(dict, key) {
  const result = lookup(dict.root, key, getHash(key));
  return result !== noElementMarker ? Result$Ok(result) : errorNil;
}
function lookup(node, key, hash) {
  for (let shift = 0;shift < 32; shift += bits) {
    const data2 = node.data;
    const bit = hashbit(hash, shift);
    if (node.nodemap & bit) {
      node = data2[data2.length - 1 - index(node.nodemap, bit)];
    } else if (node.datamap & bit) {
      const dataidx = Math.imul(index(node.datamap, bit), 2);
      return isEqual(key, data2[dataidx]) ? data2[dataidx + 1] : noElementMarker;
    } else {
      return noElementMarker;
    }
  }
  const overflow = node.data;
  for (let i = 0;i < overflow.length; i += 2) {
    if (isEqual(key, overflow[i])) {
      return overflow[i + 1];
    }
  }
  return noElementMarker;
}
function toTransient(dict) {
  return {
    generation: nextGeneration(dict),
    root: dict.root,
    size: dict.size,
    dict
  };
}
function nextGeneration(dict) {
  const root = dict.root;
  if (root[generationKey] < Number.MAX_SAFE_INTEGER) {
    return root[generationKey] + 1;
  }
  const queue = [root];
  while (queue.length) {
    const node = queue.pop();
    node[generationKey] = 0;
    const nodeStart = data.length - popcount(node.nodemap);
    for (let i = nodeStart;i < node.data.length; ++i) {
      queue.push(node.data[i]);
    }
  }
  return 1;
}
var globalTransient = /* @__PURE__ */ toTransient(emptyDict);
function insert(dict, key, value) {
  globalTransient.generation = nextGeneration(dict);
  globalTransient.size = dict.size;
  const hash = getHash(key);
  const root = insertIntoNode(globalTransient, dict.root, key, value, hash, 0);
  if (root === dict.root) {
    return dict;
  }
  return new Dict(globalTransient.size, root);
}
function insertIntoNode(transient, node, key, value, hash, shift) {
  const data2 = node.data;
  const generation = transient.generation;
  if (shift > 32) {
    for (let i = 0;i < data2.length; i += 2) {
      if (isEqual(key, data2[i])) {
        return copyAndSet(node, generation, i + 1, value);
      }
    }
    transient.size += 1;
    return copyAndInsertPair(node, generation, 0, data2.length, key, value);
  }
  const bit = hashbit(hash, shift);
  if (node.nodemap & bit) {
    const nodeidx2 = data2.length - 1 - index(node.nodemap, bit);
    let child2 = data2[nodeidx2];
    child2 = insertIntoNode(transient, child2, key, value, hash, shift + bits);
    return copyAndSet(node, generation, nodeidx2, child2);
  }
  const dataidx = Math.imul(index(node.datamap, bit), 2);
  if ((node.datamap & bit) === 0) {
    transient.size += 1;
    return copyAndInsertPair(node, generation, bit, dataidx, key, value);
  }
  if (isEqual(key, data2[dataidx])) {
    return copyAndSet(node, generation, dataidx + 1, value);
  }
  const childShift = shift + bits;
  let child = emptyNode;
  child = insertIntoNode(transient, child, key, value, hash, childShift);
  const key2 = data2[dataidx];
  const value2 = data2[dataidx + 1];
  const hash2 = getHash(key2);
  child = insertIntoNode(transient, child, key2, value2, hash2, childShift);
  transient.size -= 1;
  const length = data2.length;
  const nodeidx = length - 1 - index(node.nodemap, bit);
  const newData = new Array(length - 1);
  let readIndex = 0;
  let writeIndex = 0;
  while (readIndex < dataidx)
    newData[writeIndex++] = data2[readIndex++];
  readIndex += 2;
  while (readIndex <= nodeidx)
    newData[writeIndex++] = data2[readIndex++];
  newData[writeIndex++] = child;
  while (readIndex < length)
    newData[writeIndex++] = data2[readIndex++];
  return makeNode(generation, node.datamap ^ bit, node.nodemap | bit, newData);
}
function fold(dict, state, fun) {
  const queue = [dict.root];
  while (queue.length) {
    const node = queue.pop();
    const data2 = node.data;
    const edgesStart = data2.length - popcount(node.nodemap);
    for (let i = 0;i < edgesStart; i += 2) {
      state = fun(state, data2[i], data2[i + 1]);
    }
    for (let i = edgesStart;i < data2.length; ++i) {
      queue.push(data2[i]);
    }
  }
  return state;
}
function popcount(n) {
  n -= n >>> 1 & 1431655765;
  n = (n & 858993459) + (n >>> 2 & 858993459);
  return Math.imul(n + (n >>> 4) & 252645135, 16843009) >>> 24;
}
function index(bitmap, bit) {
  return popcount(bitmap & bit - 1);
}
function hashbit(hash, shift) {
  return 1 << (hash >>> shift & mask);
}

// build/dev/javascript/gleam_stdlib/gleam/option.mjs
class Some extends CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
var Option$isSome = (value) => value instanceof Some;
var Option$Some$0 = (value) => value[0];

class None extends CustomType {
}
var Option$None$const = new None;
function is_some(option) {
  return !(option instanceof None);
}
function to_result(option, e) {
  if (option instanceof Some) {
    let a = option[0];
    return new Ok2(a);
  } else {
    return new Error2(e);
  }
}
function from_result(result) {
  if (result instanceof Ok2) {
    let a = result[0];
    return new Some(a);
  } else {
    return Option$None$const;
  }
}
function unwrap(option, default$) {
  if (option instanceof Some) {
    let x = option[0];
    return x;
  } else {
    return default$;
  }
}

// build/dev/javascript/gleam_stdlib/gleam/dict.mjs
function keys(dict) {
  return fold(dict, List$Empty$const, (acc, key, _) => {
    return prepend(key, acc);
  });
}

// build/dev/javascript/gleam_stdlib/gleam/order.mjs
class Lt extends CustomType {
}
var Order$Lt$const = new Lt;
var Order$Lt = () => Order$Lt$const;
class Eq extends CustomType {
}
var Order$Eq$const = new Eq;
var Order$Eq = () => Order$Eq$const;
class Gt extends CustomType {
}
var Order$Gt$const = new Gt;
var Order$Gt = () => Order$Gt$const;

// build/dev/javascript/gleam_stdlib/gleam/int.mjs
function max(a, b) {
  let $ = a > b;
  if ($) {
    return a;
  } else {
    return b;
  }
}
function min(a, b) {
  let $ = a < b;
  if ($) {
    return a;
  } else {
    return b;
  }
}
function compare(a, b) {
  let $ = a === b;
  if ($) {
    return Order$Eq$const;
  } else {
    let $1 = a < b;
    if ($1) {
      return Order$Lt$const;
    } else {
      return Order$Gt$const;
    }
  }
}
function modulo(dividend, divisor) {
  if (divisor === 0) {
    return new Error2(undefined);
  } else {
    let remainder$1 = remainderInt(dividend, divisor);
    let $ = remainder$1 * divisor < 0;
    if ($) {
      return new Ok2(remainder$1 + divisor);
    } else {
      return new Ok2(remainder$1);
    }
  }
}

// build/dev/javascript/gleam_stdlib/gleam/string_tree.mjs
class All extends CustomType {
}
var Direction$All$const = new All;

// build/dev/javascript/gleam_stdlib/gleam/string.mjs
class Leading extends CustomType {
}
var Direction$Leading$const = new Leading;

class Trailing extends CustomType {
}
var Direction$Trailing$const = new Trailing;
function replace(string2, pattern, substitute) {
  let _pipe = string2;
  let _pipe$1 = identity(_pipe);
  let _pipe$2 = string_replace(_pipe$1, pattern, substitute);
  return identity(_pipe$2);
}
function drop_start(string2, num_graphemes) {
  let $ = num_graphemes <= 0;
  if ($) {
    return string2;
  } else {
    let prefix = string_grapheme_slice(string2, 0, num_graphemes);
    let prefix_size = byte_size(prefix);
    return string_byte_slice(string2, prefix_size, byte_size(string2) - prefix_size);
  }
}
function split2(x, substring) {
  if (substring === "") {
    return graphemes(x);
  } else {
    let _pipe = x;
    let _pipe$1 = identity(_pipe);
    let _pipe$2 = split(_pipe$1, substring);
    return map2(_pipe$2, identity);
  }
}
function concat_loop(loop$strings, loop$accumulator) {
  while (true) {
    let strings = loop$strings;
    let accumulator = loop$accumulator;
    if (strings instanceof Empty) {
      return accumulator;
    } else {
      let string2 = strings.head;
      let strings$1 = strings.tail;
      loop$strings = strings$1;
      loop$accumulator = accumulator + string2;
    }
  }
}
function concat2(strings) {
  return concat_loop(strings, "");
}
function join_loop(loop$strings, loop$separator, loop$accumulator) {
  while (true) {
    let strings = loop$strings;
    let separator = loop$separator;
    let accumulator = loop$accumulator;
    if (strings instanceof Empty) {
      return accumulator;
    } else {
      let string2 = strings.head;
      let strings$1 = strings.tail;
      loop$strings = strings$1;
      loop$separator = separator;
      loop$accumulator = accumulator + separator + string2;
    }
  }
}
function join(strings, separator) {
  if (strings instanceof Empty) {
    return "";
  } else {
    let first$1 = strings.head;
    let rest = strings.tail;
    return join_loop(rest, separator, first$1);
  }
}
function trim(string2) {
  let _pipe = string2;
  let _pipe$1 = trim_start(_pipe);
  return trim_end(_pipe$1);
}

// build/dev/javascript/gleam_stdlib/gleam/dynamic/decode.mjs
class DecodeError extends CustomType {
  constructor(expected, found, path) {
    super();
    this.expected = expected;
    this.found = found;
    this.path = path;
  }
}
var DecodeError$DecodeError = (expected, found, path) => new DecodeError(expected, found, path);
class Decoder extends CustomType {
  constructor(function$) {
    super();
    this.function = function$;
  }
}
var dynamic = /* @__PURE__ */ new Decoder(decode_dynamic);
var float2 = /* @__PURE__ */ new Decoder(decode_float);
var int2 = /* @__PURE__ */ new Decoder(decode_int);
var string3 = /* @__PURE__ */ new Decoder(decode_string);
var bool = /* @__PURE__ */ new Decoder(decode_bool);
function decode_dynamic(data2) {
  return [data2, List$Empty$const];
}
function run(data2, decoder) {
  let $ = decoder.function(data2);
  let maybe_invalid_data = $[0];
  let errors = $[1];
  if (errors instanceof Empty) {
    return new Ok2(maybe_invalid_data);
  } else {
    return new Error2(errors);
  }
}
function run_dynamic_function(data2, name, f) {
  let $ = f(data2);
  if ($ instanceof Ok2) {
    let data$1 = $[0];
    return [data$1, List$Empty$const];
  } else {
    let placeholder = $[0];
    return [
      placeholder,
      prepend(new DecodeError(name, classify_dynamic(data2), List$Empty$const), List$Empty$const)
    ];
  }
}
function decode_float(data2) {
  return run_dynamic_function(data2, "Float", float);
}
function map3(decoder, transformer) {
  return new Decoder((d) => {
    let $ = decoder.function(d);
    let data2 = $[0];
    let errors = $[1];
    return [transformer(data2), errors];
  });
}
function decode_int(data2) {
  return run_dynamic_function(data2, "Int", int);
}
function decode_string(data2) {
  return run_dynamic_function(data2, "String", string2);
}
function run_decoders(loop$data, loop$failure, loop$decoders) {
  while (true) {
    let data2 = loop$data;
    let failure = loop$failure;
    let decoders = loop$decoders;
    if (decoders instanceof Empty) {
      return failure;
    } else {
      let decoder = decoders.head;
      let decoders$1 = decoders.tail;
      let $ = decoder.function(data2);
      let layer = $;
      let errors = $[1];
      if (errors instanceof Empty) {
        return layer;
      } else {
        loop$data = data2;
        loop$failure = failure;
        loop$decoders = decoders$1;
      }
    }
  }
}
function one_of(first, alternatives) {
  return new Decoder((dynamic_data) => {
    let $ = first.function(dynamic_data);
    let layer = $;
    let errors = $[1];
    if (errors instanceof Empty) {
      return layer;
    } else {
      return run_decoders(dynamic_data, layer, alternatives);
    }
  });
}
function path_segment_to_string(key) {
  let decoder = one_of(string3, prepend((() => {
    let _pipe = int2;
    return map3(_pipe, to_string);
  })(), prepend((() => {
    let _pipe = float2;
    return map3(_pipe, float_to_string);
  })(), List$Empty$const)));
  let $ = run(key, decoder);
  if ($ instanceof Ok2) {
    let key$1 = $[0];
    return key$1;
  } else {
    return "<" + classify_dynamic(key) + ">";
  }
}
function push_path(layer, path) {
  let path$1 = map2(path, (key) => {
    let _pipe = key;
    let _pipe$1 = identity(_pipe);
    return path_segment_to_string(_pipe$1);
  });
  let errors = map2(layer[1], (error) => {
    return new DecodeError(error.expected, error.found, append2(path$1, error.path));
  });
  return [layer[0], errors];
}
function list2(inner) {
  return new Decoder((data2) => {
    return list(data2, inner.function, (p, k) => {
      return push_path(p, prepend(k, List$Empty$const));
    }, 0, List$Empty$const);
  });
}
function index3(loop$path, loop$position, loop$inner, loop$data, loop$handle_miss) {
  while (true) {
    let path = loop$path;
    let position = loop$position;
    let inner = loop$inner;
    let data2 = loop$data;
    let handle_miss = loop$handle_miss;
    if (path instanceof Empty) {
      let _pipe = data2;
      let _pipe$1 = inner(_pipe);
      return push_path(_pipe$1, reverse(position));
    } else {
      let key = path.head;
      let path$1 = path.tail;
      let $ = index2(data2, key);
      if ($ instanceof Ok2) {
        let $1 = $[0];
        if ($1 instanceof Some) {
          let data$1 = $1[0];
          loop$path = path$1;
          loop$position = prepend(key, position);
          loop$inner = inner;
          loop$data = data$1;
          loop$handle_miss = handle_miss;
        } else {
          return handle_miss(data2, prepend(key, position));
        }
      } else {
        let kind = $[0];
        let $1 = inner(data2);
        let default$ = $1[0];
        let _pipe = [
          default$,
          prepend(new DecodeError(kind, classify_dynamic(data2), List$Empty$const), List$Empty$const)
        ];
        return push_path(_pipe, reverse(position));
      }
    }
  }
}
function subfield(field_path, field_decoder, next) {
  return new Decoder((data2) => {
    let $ = index3(field_path, List$Empty$const, field_decoder.function, data2, (data3, position) => {
      let $12 = field_decoder.function(data3);
      let default$ = $12[0];
      let _pipe = [
        default$,
        prepend(new DecodeError("Field", "Nothing", List$Empty$const), List$Empty$const)
      ];
      return push_path(_pipe, reverse(position));
    });
    let out = $[0];
    let errors1 = $[1];
    let $1 = next(out).function(data2);
    let out$1 = $1[0];
    let errors2 = $1[1];
    return [out$1, append2(errors1, errors2)];
  });
}
function success(data2) {
  return new Decoder((_) => {
    return [data2, List$Empty$const];
  });
}
function decode_error(expected, found) {
  return prepend(new DecodeError(expected, classify_dynamic(found), List$Empty$const), List$Empty$const);
}
function field(field_name, field_decoder, next) {
  return subfield(prepend(field_name, List$Empty$const), field_decoder, next);
}
function decode_bool(data2) {
  let $ = isEqual(identity(true), data2);
  if ($) {
    return [true, List$Empty$const];
  } else {
    let $1 = isEqual(identity(false), data2);
    if ($1) {
      return [false, List$Empty$const];
    } else {
      return [false, decode_error("Bool", data2)];
    }
  }
}
function optional(inner) {
  return new Decoder((data2) => {
    let $ = is_null(data2);
    if ($) {
      return [Option$None$const, List$Empty$const];
    } else {
      let $1 = inner.function(data2);
      let data$1 = $1[0];
      let errors = $1[1];
      return [new Some(data$1), errors];
    }
  });
}
function then$(decoder, next) {
  return new Decoder((dynamic_data) => {
    let $ = decoder.function(dynamic_data);
    let data2 = $[0];
    let errors = $[1];
    let decoder$1 = next(data2);
    let $1 = decoder$1.function(dynamic_data);
    let layer = $1;
    let data$1 = $1[0];
    if (errors instanceof Empty) {
      return layer;
    } else {
      return [data$1, errors];
    }
  });
}
function failure(placeholder, name) {
  return new Decoder((d) => {
    return [placeholder, decode_error(name, d)];
  });
}

// build/dev/javascript/gleam_stdlib/gleam_stdlib.mjs
var Nil = undefined;
function identity(x) {
  return x;
}
function parse_int(value) {
  if (/^[-+]?(\d+)$/.test(value)) {
    return Result$Ok(parseInt(value));
  } else {
    return Result$Error(Nil);
  }
}
function to_string(term) {
  return term.toString();
}
function string_replace(string4, target, substitute) {
  return string4.replaceAll(target, substitute);
}
function string_length(string4) {
  if (string4 === "") {
    return 0;
  }
  const iterator = graphemes_iterator(string4);
  if (iterator) {
    let i = 0;
    for (const _ of iterator) {
      i++;
    }
    return i;
  } else {
    return string4.match(/./gsu).length;
  }
}
function graphemes(string4) {
  const iterator = graphemes_iterator(string4);
  if (iterator) {
    return arrayToList(Array.from(iterator).map((item) => item.segment));
  } else {
    return arrayToList(string4.match(/./gsu));
  }
}
var segmenter = undefined;
function graphemes_iterator(string4) {
  if (globalThis.Intl && Intl.Segmenter) {
    segmenter ||= new Intl.Segmenter;
    return segmenter.segment(string4)[Symbol.iterator]();
  }
}
function pop_grapheme(string4) {
  let first;
  const iterator = graphemes_iterator(string4);
  if (iterator) {
    first = iterator.next().value?.segment;
  } else {
    first = string4.match(/./su)?.[0];
  }
  if (first) {
    return Result$Ok([first, string4.slice(first.length)]);
  } else {
    return Result$Error(Nil);
  }
}
function pop_codeunit(str) {
  return [str.charCodeAt(0) | 0, str.slice(1)];
}
function lowercase(string4) {
  return string4.toLowerCase();
}
function split(xs, pattern) {
  return arrayToList(xs.split(pattern));
}
function string_byte_slice(string4, index4, length2) {
  return string4.slice(index4, index4 + length2);
}
function string_grapheme_slice(string4, idx, len) {
  if (len <= 0 || idx >= string4.length) {
    return "";
  }
  const iterator = graphemes_iterator(string4);
  if (iterator) {
    while (idx-- > 0) {
      iterator.next();
    }
    let result = "";
    while (len-- > 0) {
      const v = iterator.next().value;
      if (v === undefined) {
        break;
      }
      result += v.segment;
    }
    return result;
  } else {
    return string4.match(/./gsu).slice(idx, idx + len).join("");
  }
}
function string_codeunit_slice(str, from2, length2) {
  return str.slice(from2, from2 + length2);
}
function contains_string(haystack, needle) {
  return haystack.indexOf(needle) >= 0;
}
function starts_with(haystack, needle) {
  return haystack.startsWith(needle);
}
function ends_with(haystack, needle) {
  return haystack.endsWith(needle);
}
var unicode_whitespaces = [
  " ",
  "\t",
  `
`,
  "\v",
  "\f",
  "\r",
  "",
  "\u2028",
  "\u2029"
].join("");
var trim_start_regex = /* @__PURE__ */ new RegExp(`^[${unicode_whitespaces}]*`);
var trim_end_regex = /* @__PURE__ */ new RegExp(`[${unicode_whitespaces}]*$`);
function trim_start(string4) {
  return string4.replace(trim_start_regex, "");
}
function trim_end(string4) {
  return string4.replace(trim_end_regex, "");
}
function floor(float3) {
  return Math.floor(float3);
}
function round2(float3) {
  return Math.round(float3);
}
function unsafe_percent_decode_query(string4) {
  return decodeURIComponent((string4 || "").replaceAll("+", " "));
}
function percent_encode(string4) {
  return encodeURIComponent(string4).replaceAll("%2B", "+");
}
function parse_query(query) {
  try {
    const pairs = [];
    for (const section of query.split("&")) {
      const [key, value] = section.split("=");
      if (!key)
        continue;
      const decodedKey = unsafe_percent_decode_query(key);
      const decodedValue = unsafe_percent_decode_query(value);
      pairs.push([decodedKey, decodedValue]);
    }
    return Result$Ok(arrayToList(pairs));
  } catch {
    return Result$Error(Nil);
  }
}
function classify_dynamic(data2) {
  if (typeof data2 === "string") {
    return "String";
  } else if (typeof data2 === "boolean") {
    return "Bool";
  } else if (isResult(data2)) {
    return "Result";
  } else if (isList(data2)) {
    return "List";
  } else if (data2 instanceof BitArray) {
    return "BitArray";
  } else if (data2 instanceof Dict) {
    return "Dict";
  } else if (Number.isInteger(data2)) {
    return "Int";
  } else if (Array.isArray(data2)) {
    return `Array`;
  } else if (typeof data2 === "number") {
    return "Float";
  } else if (data2 === null) {
    return "Nil";
  } else if (data2 === undefined) {
    return "Nil";
  } else {
    const type = typeof data2;
    return type.charAt(0).toUpperCase() + type.slice(1);
  }
}
function byte_size(string4) {
  return new TextEncoder().encode(string4).length;
}
var MIN_I32 = -(2 ** 31);
var MAX_I32 = 2 ** 31 - 1;
var U32 = 2 ** 32;
var MAX_SAFE = Number.MAX_SAFE_INTEGER;
var MIN_SAFE = Number.MIN_SAFE_INTEGER;
function float_to_string(float3) {
  const string4 = float3.toString().replace("+", "");
  if (string4.indexOf(".") >= 0) {
    return string4;
  } else {
    const index4 = string4.indexOf("e");
    if (index4 >= 0) {
      return string4.slice(0, index4) + ".0" + string4.slice(index4);
    } else {
      return string4 + ".0";
    }
  }
}

class Inspector {
  #references = new Set;
  inspect(v) {
    const t = typeof v;
    if (v === true)
      return "True";
    if (v === false)
      return "False";
    if (v === null)
      return "//js(null)";
    if (v === undefined)
      return "Nil";
    if (t === "string")
      return this.#string(v);
    if (t === "bigint" || Number.isInteger(v))
      return v.toString();
    if (t === "number")
      return float_to_string(v);
    if (v instanceof UtfCodepoint)
      return this.#utfCodepoint(v);
    if (v instanceof BitArray)
      return this.#bit_array(v);
    if (v instanceof RegExp)
      return `//js(${v})`;
    if (v instanceof Date)
      return `//js(Date("${v.toISOString()}"))`;
    if (v instanceof globalThis.Error)
      return `//js(${v.toString()})`;
    if (v instanceof Function) {
      const args = [];
      for (const i of Array(v.length).keys())
        args.push(String.fromCharCode(i + 97));
      return `//fn(${args.join(", ")}) { ... }`;
    }
    if (this.#references.size === this.#references.add(v).size) {
      return "//js(circular reference)";
    }
    let printed;
    if (Array.isArray(v)) {
      printed = `#(${v.map((v2) => this.inspect(v2)).join(", ")})`;
    } else if (isList(v)) {
      printed = this.#list(v);
    } else if (v instanceof CustomType) {
      printed = this.#customType(v);
    } else if (v instanceof Dict) {
      printed = this.#dict(v);
    } else if (v instanceof Set) {
      return `//js(Set(${[...v].map((v2) => this.inspect(v2)).join(", ")}))`;
    } else {
      printed = this.#object(v);
    }
    this.#references.delete(v);
    return printed;
  }
  #object(v) {
    const name = Object.getPrototypeOf(v)?.constructor?.name || "Object";
    const props = [];
    for (const k of Object.keys(v)) {
      props.push(`${this.inspect(k)}: ${this.inspect(v[k])}`);
    }
    const body = props.length ? " " + props.join(", ") + " " : "";
    const head = name === "Object" ? "" : name + " ";
    return `//js(${head}{${body}})`;
  }
  #dict(map4) {
    let body = "dict.from_list([";
    let first = true;
    body = fold(map4, body, (body2, key, value) => {
      if (!first)
        body2 = body2 + ", ";
      first = false;
      return body2 + "#(" + this.inspect(key) + ", " + this.inspect(value) + ")";
    });
    return body + "])";
  }
  #customType(record) {
    const props = Object.keys(record).map((label) => {
      const value = this.inspect(record[label]);
      return isNaN(parseInt(label)) ? `${label}: ${value}` : value;
    }).join(", ");
    return props ? `${record.constructor.name}(${props})` : record.constructor.name;
  }
  #list(list3) {
    if (List$isEmpty(list3)) {
      return "[]";
    }
    let char_out = 'charlist.from_string("';
    let list_out = "[";
    let current = list3;
    while (List$isNonEmpty(current)) {
      let element = current.head;
      current = current.tail;
      if (list_out !== "[") {
        list_out += ", ";
      }
      list_out += this.inspect(element);
      if (char_out) {
        if (Number.isInteger(element) && element >= 32 && element <= 126) {
          char_out += String.fromCharCode(element);
        } else {
          char_out = null;
        }
      }
    }
    if (char_out) {
      return char_out + '")';
    } else {
      return list_out + "]";
    }
  }
  #string(str) {
    let new_str = '"';
    for (let i = 0;i < str.length; i++) {
      const char = str[i];
      switch (char) {
        case `
`:
          new_str += "\\n";
          break;
        case "\r":
          new_str += "\\r";
          break;
        case "\t":
          new_str += "\\t";
          break;
        case "\f":
          new_str += "\\f";
          break;
        case "\\":
          new_str += "\\\\";
          break;
        case '"':
          new_str += "\\\"";
          break;
        default:
          if (char < " " || char > "~" && char < " ") {
            new_str += "\\u{" + char.charCodeAt(0).toString(16).toUpperCase().padStart(4, "0") + "}";
          } else {
            new_str += char;
          }
      }
    }
    new_str += '"';
    return new_str;
  }
  #utfCodepoint(codepoint2) {
    return `//utfcodepoint(${String.fromCodePoint(codepoint2.value)})`;
  }
  #bit_array(bits2) {
    if (bits2.bitSize === 0) {
      return "<<>>";
    }
    let acc = "<<";
    for (let i = 0;i < bits2.byteSize - 1; i++) {
      acc += bits2.byteAt(i).toString();
      acc += ", ";
    }
    if (bits2.byteSize * 8 === bits2.bitSize) {
      acc += bits2.byteAt(bits2.byteSize - 1).toString();
    } else {
      const trailingBitsCount = bits2.bitSize % 8;
      acc += bits2.byteAt(bits2.byteSize - 1) >> 8 - trailingBitsCount;
      acc += `:size(${trailingBitsCount})`;
    }
    acc += ">>";
    return acc;
  }
}
function index2(data2, key) {
  if (data2 instanceof Dict) {
    const result = get(data2, key);
    return Result$Ok(result.isOk() ? new Some(result[0]) : new None);
  }
  if (data2 instanceof WeakMap || data2 instanceof Map) {
    const token = {};
    const entry = data2.get(key, token);
    if (entry === token)
      return Result$Ok(new None);
    return Result$Ok(new Some(entry));
  }
  const key_is_int = Number.isInteger(key);
  if (key_is_int && key >= 0 && key < 8 && isList(data2)) {
    let i = 0;
    for (const value of data2) {
      if (i === key)
        return Result$Ok(new Some(value));
      i++;
    }
    return Result$Error("Indexable");
  }
  if (key_is_int && Array.isArray(data2) || data2 && typeof data2 === "object" || data2 && Object.getPrototypeOf(data2) === Object.prototype) {
    if (key in data2)
      return Result$Ok(new Some(data2[key]));
    return Result$Ok(new None);
  }
  return Result$Error(key_is_int ? "Indexable" : "Dict");
}
function list(data2, decode, pushPath, index4, emptyList) {
  if (!(isList(data2) || Array.isArray(data2))) {
    const error = DecodeError$DecodeError("List", classify_dynamic(data2), emptyList);
    return [emptyList, arrayToList([error])];
  }
  const decoded = [];
  for (const element of data2) {
    const layer = decode(element);
    const [out, errors] = layer;
    if (List$isNonEmpty(errors)) {
      const [_, errors2] = pushPath(layer, index4.toString());
      return [emptyList, errors2];
    }
    decoded.push(out);
    index4++;
  }
  return [arrayToList(decoded), emptyList];
}
function float(data2) {
  if (typeof data2 === "number")
    return Result$Ok(data2);
  return Result$Error(0);
}
function int(data2) {
  if (Number.isInteger(data2))
    return Result$Ok(data2);
  return Result$Error(0);
}
function string2(data2) {
  if (typeof data2 === "string")
    return Result$Ok(data2);
  return Result$Error("");
}
function is_null(data2) {
  return data2 === null || data2 === undefined;
}
function arrayToList(array) {
  let list3 = List$Empty();
  let i = array.length;
  while (i--) {
    list3 = List$NonEmpty(array[i], list3);
  }
  return list3;
}
function isList(data2) {
  return List$isEmpty(data2) || List$isNonEmpty(data2);
}
function isResult(data2) {
  return Result$isOk(data2) || Result$isError(data2);
}

// build/dev/javascript/gleam_stdlib/gleam/float.mjs
function negate(x) {
  return -1 * x;
}
function round(x) {
  let $ = x >= 0;
  if ($) {
    return round2(x);
  } else {
    return 0 - round2(negate(x));
  }
}

// build/dev/javascript/gleam_stdlib/gleam/list.mjs
class Ascending extends CustomType {
}
var Sorting$Ascending$const = new Ascending;

class Descending extends CustomType {
}
var Sorting$Descending$const = new Descending;
function length_loop(loop$list, loop$count) {
  while (true) {
    let list3 = loop$list;
    let count = loop$count;
    if (list3 instanceof Empty) {
      return count;
    } else {
      let list$1 = list3.tail;
      loop$list = list$1;
      loop$count = count + 1;
    }
  }
}
function length2(list3) {
  return length_loop(list3, 0);
}
function reverse_and_prepend(loop$prefix, loop$suffix) {
  while (true) {
    let prefix = loop$prefix;
    let suffix = loop$suffix;
    if (prefix instanceof Empty) {
      return suffix;
    } else {
      let first$1 = prefix.head;
      let rest$1 = prefix.tail;
      loop$prefix = rest$1;
      loop$suffix = prepend(first$1, suffix);
    }
  }
}
function reverse(list3) {
  return reverse_and_prepend(list3, List$Empty$const);
}
function contains(loop$list, loop$elem) {
  while (true) {
    let list3 = loop$list;
    let elem = loop$elem;
    if (list3 instanceof Empty) {
      return false;
    } else {
      let first$1 = list3.head;
      if (isEqual(first$1, elem)) {
        return true;
      } else {
        let rest$1 = list3.tail;
        loop$list = rest$1;
        loop$elem = elem;
      }
    }
  }
}
function filter_loop(loop$list, loop$fun, loop$acc) {
  while (true) {
    let list3 = loop$list;
    let fun = loop$fun;
    let acc = loop$acc;
    if (list3 instanceof Empty) {
      return reverse(acc);
    } else {
      let first$1 = list3.head;
      let rest$1 = list3.tail;
      let _block;
      let $ = fun(first$1);
      if ($) {
        _block = prepend(first$1, acc);
      } else {
        _block = acc;
      }
      let new_acc = _block;
      loop$list = rest$1;
      loop$fun = fun;
      loop$acc = new_acc;
    }
  }
}
function filter(list3, predicate) {
  return filter_loop(list3, predicate, List$Empty$const);
}
function filter_map_loop(loop$list, loop$fun, loop$acc) {
  while (true) {
    let list3 = loop$list;
    let fun = loop$fun;
    let acc = loop$acc;
    if (list3 instanceof Empty) {
      return reverse(acc);
    } else {
      let first$1 = list3.head;
      let rest$1 = list3.tail;
      let _block;
      let $ = fun(first$1);
      if ($ instanceof Ok2) {
        let first$2 = $[0];
        _block = prepend(first$2, acc);
      } else {
        _block = acc;
      }
      let new_acc = _block;
      loop$list = rest$1;
      loop$fun = fun;
      loop$acc = new_acc;
    }
  }
}
function filter_map(list3, fun) {
  return filter_map_loop(list3, fun, List$Empty$const);
}
function map_loop(loop$list, loop$fun, loop$acc) {
  while (true) {
    let list3 = loop$list;
    let fun = loop$fun;
    let acc = loop$acc;
    if (list3 instanceof Empty) {
      return reverse(acc);
    } else {
      let first$1 = list3.head;
      let rest$1 = list3.tail;
      loop$list = rest$1;
      loop$fun = fun;
      loop$acc = prepend(fun(first$1), acc);
    }
  }
}
function map2(list3, fun) {
  return map_loop(list3, fun, List$Empty$const);
}
function append_loop(loop$first, loop$second) {
  while (true) {
    let first = loop$first;
    let second = loop$second;
    if (first instanceof Empty) {
      return second;
    } else {
      let first$1 = first.head;
      let rest$1 = first.tail;
      loop$first = rest$1;
      loop$second = prepend(first$1, second);
    }
  }
}
function append2(first, second) {
  return append_loop(reverse(first), second);
}
function prepend2(list3, item) {
  return prepend(item, list3);
}
function flatten_loop(loop$lists, loop$acc) {
  while (true) {
    let lists = loop$lists;
    let acc = loop$acc;
    if (lists instanceof Empty) {
      return reverse(acc);
    } else {
      let list3 = lists.head;
      let further_lists = lists.tail;
      loop$lists = further_lists;
      loop$acc = reverse_and_prepend(list3, acc);
    }
  }
}
function flatten(lists) {
  return flatten_loop(lists, List$Empty$const);
}
function flat_map(list3, fun) {
  return flatten(map2(list3, fun));
}
function fold2(loop$list, loop$initial, loop$fun) {
  while (true) {
    let list3 = loop$list;
    let initial = loop$initial;
    let fun = loop$fun;
    if (list3 instanceof Empty) {
      return initial;
    } else {
      let first$1 = list3.head;
      let rest$1 = list3.tail;
      loop$list = rest$1;
      loop$initial = fun(initial, first$1);
      loop$fun = fun;
    }
  }
}
function find(loop$list, loop$is_desired) {
  while (true) {
    let list3 = loop$list;
    let is_desired = loop$is_desired;
    if (list3 instanceof Empty) {
      return new Error2(undefined);
    } else {
      let first$1 = list3.head;
      let rest$1 = list3.tail;
      let $ = is_desired(first$1);
      if ($) {
        return new Ok2(first$1);
      } else {
        loop$list = rest$1;
        loop$is_desired = is_desired;
      }
    }
  }
}
function find_map(loop$list, loop$fun) {
  while (true) {
    let list3 = loop$list;
    let fun = loop$fun;
    if (list3 instanceof Empty) {
      return new Error2(undefined);
    } else {
      let first$1 = list3.head;
      let rest$1 = list3.tail;
      let $ = fun(first$1);
      if ($ instanceof Ok2) {
        return $;
      } else {
        loop$list = rest$1;
        loop$fun = fun;
      }
    }
  }
}
function merge_descendings(loop$list1, loop$list2, loop$compare, loop$acc) {
  while (true) {
    let list1 = loop$list1;
    let list22 = loop$list2;
    let compare3 = loop$compare;
    let acc = loop$acc;
    if (list1 instanceof Empty) {
      let list3 = list22;
      return reverse_and_prepend(list3, acc);
    } else if (list22 instanceof Empty) {
      let list3 = list1;
      return reverse_and_prepend(list3, acc);
    } else {
      let first1 = list1.head;
      let rest1 = list1.tail;
      let first2 = list22.head;
      let rest2 = list22.tail;
      let $ = compare3(first1, first2);
      if ($ instanceof Lt) {
        loop$list1 = list1;
        loop$list2 = rest2;
        loop$compare = compare3;
        loop$acc = prepend(first2, acc);
      } else if ($ instanceof Eq) {
        loop$list1 = rest1;
        loop$list2 = list22;
        loop$compare = compare3;
        loop$acc = prepend(first1, acc);
      } else {
        loop$list1 = rest1;
        loop$list2 = list22;
        loop$compare = compare3;
        loop$acc = prepend(first1, acc);
      }
    }
  }
}
function merge_descending_pairs(loop$sequences, loop$compare, loop$acc) {
  while (true) {
    let sequences = loop$sequences;
    let compare3 = loop$compare;
    let acc = loop$acc;
    if (sequences instanceof Empty) {
      return reverse(acc);
    } else {
      let $ = sequences.tail;
      if ($ instanceof Empty) {
        let sequence = sequences.head;
        return reverse(prepend(reverse(sequence), acc));
      } else {
        let descending1 = sequences.head;
        let descending2 = $.head;
        let rest$1 = $.tail;
        let ascending = merge_descendings(descending1, descending2, compare3, List$Empty$const);
        loop$sequences = rest$1;
        loop$compare = compare3;
        loop$acc = prepend(ascending, acc);
      }
    }
  }
}
function merge_ascendings(loop$list1, loop$list2, loop$compare, loop$acc) {
  while (true) {
    let list1 = loop$list1;
    let list22 = loop$list2;
    let compare3 = loop$compare;
    let acc = loop$acc;
    if (list1 instanceof Empty) {
      let list3 = list22;
      return reverse_and_prepend(list3, acc);
    } else if (list22 instanceof Empty) {
      let list3 = list1;
      return reverse_and_prepend(list3, acc);
    } else {
      let first1 = list1.head;
      let rest1 = list1.tail;
      let first2 = list22.head;
      let rest2 = list22.tail;
      let $ = compare3(first1, first2);
      if ($ instanceof Lt) {
        loop$list1 = rest1;
        loop$list2 = list22;
        loop$compare = compare3;
        loop$acc = prepend(first1, acc);
      } else if ($ instanceof Eq) {
        loop$list1 = list1;
        loop$list2 = rest2;
        loop$compare = compare3;
        loop$acc = prepend(first2, acc);
      } else {
        loop$list1 = list1;
        loop$list2 = rest2;
        loop$compare = compare3;
        loop$acc = prepend(first2, acc);
      }
    }
  }
}
function merge_ascending_pairs(loop$sequences, loop$compare, loop$acc) {
  while (true) {
    let sequences = loop$sequences;
    let compare3 = loop$compare;
    let acc = loop$acc;
    if (sequences instanceof Empty) {
      return reverse(acc);
    } else {
      let $ = sequences.tail;
      if ($ instanceof Empty) {
        let sequence = sequences.head;
        return reverse(prepend(reverse(sequence), acc));
      } else {
        let ascending1 = sequences.head;
        let ascending2 = $.head;
        let rest$1 = $.tail;
        let descending = merge_ascendings(ascending1, ascending2, compare3, List$Empty$const);
        loop$sequences = rest$1;
        loop$compare = compare3;
        loop$acc = prepend(descending, acc);
      }
    }
  }
}
function merge_all(loop$sequences, loop$direction, loop$compare) {
  while (true) {
    let sequences = loop$sequences;
    let direction = loop$direction;
    let compare3 = loop$compare;
    if (sequences instanceof Empty) {
      return sequences;
    } else if (direction instanceof Ascending) {
      if (sequences.tail instanceof Empty) {
        let sequence = sequences.head;
        return sequence;
      } else {
        let sequences$1 = merge_ascending_pairs(sequences, compare3, List$Empty$const);
        loop$sequences = sequences$1;
        loop$direction = Sorting$Descending$const;
        loop$compare = compare3;
      }
    } else if (sequences.tail instanceof Empty) {
      let sequence = sequences.head;
      return reverse(sequence);
    } else {
      let sequences$1 = merge_descending_pairs(sequences, compare3, List$Empty$const);
      loop$sequences = sequences$1;
      loop$direction = Sorting$Ascending$const;
      loop$compare = compare3;
    }
  }
}
function sequences(loop$list, loop$compare, loop$growing, loop$direction, loop$prev, loop$acc) {
  while (true) {
    let list3 = loop$list;
    let compare3 = loop$compare;
    let growing = loop$growing;
    let direction = loop$direction;
    let prev = loop$prev;
    let acc = loop$acc;
    let growing$1 = prepend(prev, growing);
    if (list3 instanceof Empty) {
      if (direction instanceof Ascending) {
        return prepend(reverse(growing$1), acc);
      } else {
        return prepend(growing$1, acc);
      }
    } else {
      let new$1 = list3.head;
      let rest$1 = list3.tail;
      let $ = compare3(prev, new$1);
      if (direction instanceof Ascending) {
        if ($ instanceof Lt) {
          loop$list = rest$1;
          loop$compare = compare3;
          loop$growing = growing$1;
          loop$direction = direction;
          loop$prev = new$1;
          loop$acc = acc;
        } else if ($ instanceof Eq) {
          loop$list = rest$1;
          loop$compare = compare3;
          loop$growing = growing$1;
          loop$direction = direction;
          loop$prev = new$1;
          loop$acc = acc;
        } else {
          let _block;
          if (direction instanceof Ascending) {
            _block = prepend(reverse(growing$1), acc);
          } else {
            _block = prepend(growing$1, acc);
          }
          let acc$1 = _block;
          if (rest$1 instanceof Empty) {
            return prepend(prepend(new$1, List$Empty$const), acc$1);
          } else {
            let next = rest$1.head;
            let rest$2 = rest$1.tail;
            let _block$1;
            let $1 = compare3(new$1, next);
            if ($1 instanceof Lt) {
              _block$1 = Sorting$Ascending$const;
            } else if ($1 instanceof Eq) {
              _block$1 = Sorting$Ascending$const;
            } else {
              _block$1 = Sorting$Descending$const;
            }
            let direction$1 = _block$1;
            loop$list = rest$2;
            loop$compare = compare3;
            loop$growing = prepend(new$1, List$Empty$const);
            loop$direction = direction$1;
            loop$prev = next;
            loop$acc = acc$1;
          }
        }
      } else if ($ instanceof Lt) {
        let _block;
        if (direction instanceof Ascending) {
          _block = prepend(reverse(growing$1), acc);
        } else {
          _block = prepend(growing$1, acc);
        }
        let acc$1 = _block;
        if (rest$1 instanceof Empty) {
          return prepend(prepend(new$1, List$Empty$const), acc$1);
        } else {
          let next = rest$1.head;
          let rest$2 = rest$1.tail;
          let _block$1;
          let $1 = compare3(new$1, next);
          if ($1 instanceof Lt) {
            _block$1 = Sorting$Ascending$const;
          } else if ($1 instanceof Eq) {
            _block$1 = Sorting$Ascending$const;
          } else {
            _block$1 = Sorting$Descending$const;
          }
          let direction$1 = _block$1;
          loop$list = rest$2;
          loop$compare = compare3;
          loop$growing = prepend(new$1, List$Empty$const);
          loop$direction = direction$1;
          loop$prev = next;
          loop$acc = acc$1;
        }
      } else if ($ instanceof Eq) {
        let _block;
        if (direction instanceof Ascending) {
          _block = prepend(reverse(growing$1), acc);
        } else {
          _block = prepend(growing$1, acc);
        }
        let acc$1 = _block;
        if (rest$1 instanceof Empty) {
          return prepend(prepend(new$1, List$Empty$const), acc$1);
        } else {
          let next = rest$1.head;
          let rest$2 = rest$1.tail;
          let _block$1;
          let $1 = compare3(new$1, next);
          if ($1 instanceof Lt) {
            _block$1 = Sorting$Ascending$const;
          } else if ($1 instanceof Eq) {
            _block$1 = Sorting$Ascending$const;
          } else {
            _block$1 = Sorting$Descending$const;
          }
          let direction$1 = _block$1;
          loop$list = rest$2;
          loop$compare = compare3;
          loop$growing = prepend(new$1, List$Empty$const);
          loop$direction = direction$1;
          loop$prev = next;
          loop$acc = acc$1;
        }
      } else {
        loop$list = rest$1;
        loop$compare = compare3;
        loop$growing = growing$1;
        loop$direction = direction;
        loop$prev = new$1;
        loop$acc = acc;
      }
    }
  }
}
function sort(list3, compare3) {
  if (list3 instanceof Empty) {
    return list3;
  } else {
    let $ = list3.tail;
    if ($ instanceof Empty) {
      return list3;
    } else {
      let x = list3.head;
      let y = $.head;
      let rest$1 = $.tail;
      let _block;
      let $1 = compare3(x, y);
      if ($1 instanceof Lt) {
        _block = Sorting$Ascending$const;
      } else if ($1 instanceof Eq) {
        _block = Sorting$Ascending$const;
      } else {
        _block = Sorting$Descending$const;
      }
      let direction = _block;
      let sequences$1 = sequences(rest$1, compare3, prepend(x, List$Empty$const), direction, y, List$Empty$const);
      return merge_all(sequences$1, Sorting$Ascending$const, compare3);
    }
  }
}
function key_find(keyword_list, desired_key) {
  return find_map(keyword_list, (keyword) => {
    let key = keyword[0];
    let value = keyword[1];
    let $ = isEqual(key, desired_key);
    if ($) {
      return new Ok2(value);
    } else {
      return new Error2(undefined);
    }
  });
}
function key_filter(keyword_list, desired_key) {
  return filter_map(keyword_list, (keyword) => {
    let key = keyword[0];
    let value = keyword[1];
    let $ = isEqual(key, desired_key);
    if ($) {
      return new Ok2(value);
    } else {
      return new Error2(undefined);
    }
  });
}
function key_set_loop(loop$list, loop$key, loop$value, loop$inspected) {
  while (true) {
    let list3 = loop$list;
    let key = loop$key;
    let value = loop$value;
    let inspected = loop$inspected;
    if (list3 instanceof Empty) {
      return reverse(prepend([key, value], inspected));
    } else {
      let k = list3.head[0];
      if (isEqual(k, key)) {
        let rest$1 = list3.tail;
        return reverse_and_prepend(inspected, prepend([k, value], rest$1));
      } else {
        let first$1 = list3.head;
        let rest$2 = list3.tail;
        loop$list = rest$2;
        loop$key = key;
        loop$value = value;
        loop$inspected = prepend(first$1, inspected);
      }
    }
  }
}
function key_set(list3, key, value) {
  return key_set_loop(list3, key, value, List$Empty$const);
}
function each(loop$list, loop$f) {
  while (true) {
    let list3 = loop$list;
    let f = loop$f;
    if (list3 instanceof Empty) {
      return;
    } else {
      let first$1 = list3.head;
      let rest$1 = list3.tail;
      f(first$1);
      loop$list = rest$1;
      loop$f = f;
    }
  }
}
function chunk_loop(loop$list, loop$f, loop$previous_key, loop$current_chunk, loop$acc) {
  while (true) {
    let list3 = loop$list;
    let f = loop$f;
    let previous_key = loop$previous_key;
    let current_chunk = loop$current_chunk;
    let acc = loop$acc;
    if (list3 instanceof Empty) {
      return reverse(prepend(reverse(current_chunk), acc));
    } else {
      let first$1 = list3.head;
      let rest$1 = list3.tail;
      let key = f(first$1);
      let $ = isEqual(key, previous_key);
      if ($) {
        loop$list = rest$1;
        loop$f = f;
        loop$previous_key = key;
        loop$current_chunk = prepend(first$1, current_chunk);
        loop$acc = acc;
      } else {
        let new_acc = prepend(reverse(current_chunk), acc);
        loop$list = rest$1;
        loop$f = f;
        loop$previous_key = key;
        loop$current_chunk = prepend(first$1, List$Empty$const);
        loop$acc = new_acc;
      }
    }
  }
}
function chunk(list3, f) {
  if (list3 instanceof Empty) {
    return list3;
  } else {
    let first$1 = list3.head;
    let rest$1 = list3.tail;
    return chunk_loop(rest$1, f, f(first$1), prepend(first$1, List$Empty$const), List$Empty$const);
  }
}

// build/dev/javascript/gleam_stdlib/gleam/result.mjs
function map4(result, fun) {
  if (result instanceof Ok2) {
    let x = result[0];
    return new Ok2(fun(x));
  } else {
    return result;
  }
}
function map_error(result, fun) {
  if (result instanceof Ok2) {
    return result;
  } else {
    let error = result[0];
    return new Error2(fun(error));
  }
}
function try$(result, fun) {
  if (result instanceof Ok2) {
    let x = result[0];
    return fun(x);
  } else {
    return result;
  }
}
function unwrap2(result, default$) {
  if (result instanceof Ok2) {
    let v = result[0];
    return v;
  } else {
    return default$;
  }
}
function replace_error(result, error) {
  if (result instanceof Ok2) {
    return result;
  } else {
    return new Error2(error);
  }
}
function values2(results) {
  return filter_map(results, (result) => {
    return result;
  });
}
// build/dev/javascript/gleam_stdlib/gleam/bool.mjs
function guard(requirement, consequence, alternative) {
  if (requirement) {
    return consequence;
  } else {
    return alternative();
  }
}

// build/dev/javascript/gleam_http/gleam/http.mjs
class Get extends CustomType {
}
var Method$Get$const = new Get;
class Post extends CustomType {
}
var Method$Post$const = new Post;
class Head extends CustomType {
}
var Method$Head$const = new Head;
class Put extends CustomType {
}
var Method$Put$const = new Put;
class Delete extends CustomType {
}
var Method$Delete$const = new Delete;
class Trace extends CustomType {
}
var Method$Trace$const = new Trace;
class Connect extends CustomType {
}
var Method$Connect$const = new Connect;
class Options extends CustomType {
}
var Method$Options$const = new Options;
class Patch extends CustomType {
}
var Method$Patch$const = new Patch;
class Http extends CustomType {
}
var Scheme$Http$const = new Http;
class Https extends CustomType {
}
var Scheme$Https$const = new Https;
function method_to_string(method) {
  if (method instanceof Get) {
    return "GET";
  } else if (method instanceof Post) {
    return "POST";
  } else if (method instanceof Head) {
    return "HEAD";
  } else if (method instanceof Put) {
    return "PUT";
  } else if (method instanceof Delete) {
    return "DELETE";
  } else if (method instanceof Trace) {
    return "TRACE";
  } else if (method instanceof Connect) {
    return "CONNECT";
  } else if (method instanceof Options) {
    return "OPTIONS";
  } else if (method instanceof Patch) {
    return "PATCH";
  } else {
    let method$1 = method[0];
    return method$1;
  }
}
function scheme_to_string(scheme) {
  if (scheme instanceof Http) {
    return "http";
  } else {
    return "https";
  }
}
function scheme_from_string(scheme) {
  let $ = lowercase(scheme);
  if ($ === "http") {
    return new Ok2(Scheme$Http$const);
  } else if ($ === "https") {
    return new Ok2(Scheme$Https$const);
  } else {
    return new Error2(undefined);
  }
}

// build/dev/javascript/gleam_http/gleam/http/cookie.mjs
class Lax extends CustomType {
}
var SameSitePolicy$Lax$const = new Lax;
class Strict extends CustomType {
}
var SameSitePolicy$Strict$const = new Strict;
class None2 extends CustomType {
}
var SameSitePolicy$None$const = new None2;

// build/dev/javascript/gleam_http/gleam/http/response.mjs
class Response extends CustomType {
  constructor(status, headers, body) {
    super();
    this.status = status;
    this.headers = headers;
    this.body = body;
  }
}
var Response$Response = (status, headers, body) => new Response(status, headers, body);
function set_body(response, body) {
  return new Response(response.status, response.headers, body);
}
function get_header(response, key) {
  return key_find(response.headers, lowercase(key));
}
function map6(response, transform) {
  let _pipe = response.body;
  let _pipe$1 = transform(_pipe);
  return ((_capture) => {
    return set_body(response, _capture);
  })(_pipe$1);
}
// build/dev/javascript/gleam_javascript/gleam_javascript_ffi.mjs
class PromiseLayer {
  constructor(promise) {
    this.promise = promise;
  }
  static wrap(value) {
    return value instanceof Promise ? new PromiseLayer(value) : value;
  }
  static unwrap(value) {
    return value instanceof PromiseLayer ? value.promise : value;
  }
}
function resolve(value) {
  return Promise.resolve(PromiseLayer.wrap(value));
}
function then_await(promise, fn) {
  return promise.then((value) => fn(PromiseLayer.unwrap(value)));
}
function map_promise(promise, fn) {
  return promise.then((value) => PromiseLayer.wrap(fn(PromiseLayer.unwrap(value))));
}
function rescue(promise, fn) {
  return promise.catch((error) => fn(error));
}

// build/dev/javascript/gleam_javascript/gleam/javascript/promise.mjs
function tap(promise, callback) {
  let _pipe = promise;
  return map_promise(_pipe, (a) => {
    callback(a);
    return a;
  });
}
function try_await(promise, callback) {
  let _pipe = promise;
  return then_await(_pipe, (result) => {
    if (result instanceof Ok2) {
      let a = result[0];
      return callback(a);
    } else {
      let e = result[0];
      return resolve(new Error2(e));
    }
  });
}
// build/dev/javascript/gleam_json/gleam_json_ffi.mjs
function json_to_string(json) {
  return JSON.stringify(json);
}
function object(entries) {
  return Object.fromEntries(entries);
}
function identity2(x) {
  return x;
}
function do_null() {
  return null;
}
function decode(string4) {
  try {
    const result = JSON.parse(string4);
    return Result$Ok(result);
  } catch (err) {
    return Result$Error(getJsonDecodeError(err, string4));
  }
}
function getJsonDecodeError(stdErr, json) {
  if (isUnexpectedEndOfInput(stdErr))
    return DecodeError$UnexpectedEndOfInput();
  return toUnexpectedByteError(stdErr, json);
}
function isUnexpectedEndOfInput(err) {
  const unexpectedEndOfInputRegex = /((unexpected (end|eof))|(end of data)|(unterminated string)|(json( parse error|\.parse)\: expected '(\:|\}|\])'))/i;
  return unexpectedEndOfInputRegex.test(err.message);
}
function toUnexpectedByteError(err, json) {
  let converters = [
    v8UnexpectedByteError,
    oldV8UnexpectedByteError,
    jsCoreUnexpectedByteError,
    spidermonkeyUnexpectedByteError
  ];
  for (let converter of converters) {
    let result = converter(err, json);
    if (result)
      return result;
  }
  return DecodeError$UnexpectedByte("");
}
function v8UnexpectedByteError(err) {
  const regex = /unexpected token '(.)', ".+" is not valid JSON/i;
  const match = regex.exec(err.message);
  if (!match)
    return null;
  const byte = toHex(match[1]);
  return DecodeError$UnexpectedByte(byte);
}
function oldV8UnexpectedByteError(err) {
  const regex = /unexpected token (.) in JSON at position (\d+)/i;
  const match = regex.exec(err.message);
  if (!match)
    return null;
  const byte = toHex(match[1]);
  return DecodeError$UnexpectedByte(byte);
}
function spidermonkeyUnexpectedByteError(err, json) {
  const regex = /(unexpected character|expected .*) at line (\d+) column (\d+)/i;
  const match = regex.exec(err.message);
  if (!match)
    return null;
  const line = Number(match[2]);
  const column = Number(match[3]);
  const position = getPositionFromMultiline(line, column, json);
  const byte = toHex(json[position]);
  return DecodeError$UnexpectedByte(byte);
}
function jsCoreUnexpectedByteError(err) {
  const regex = /unexpected (identifier|token) "(.)"/i;
  const match = regex.exec(err.message);
  if (!match)
    return null;
  const byte = toHex(match[2]);
  return DecodeError$UnexpectedByte(byte);
}
function toHex(char) {
  return "0x" + char.charCodeAt(0).toString(16).toUpperCase();
}
function getPositionFromMultiline(line, column, string4) {
  if (line === 1)
    return column - 1;
  let currentLn = 1;
  let position = 0;
  string4.split("").find((char, idx) => {
    if (char === `
`)
      currentLn += 1;
    if (currentLn === line) {
      position = idx + column;
      return true;
    }
    return false;
  });
  return position;
}

// build/dev/javascript/gleam_json/gleam/json.mjs
class UnexpectedEndOfInput extends CustomType {
}
var DecodeError$UnexpectedEndOfInput$const = new UnexpectedEndOfInput;
var DecodeError$UnexpectedEndOfInput = () => DecodeError$UnexpectedEndOfInput$const;
class UnexpectedByte extends CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
var DecodeError$UnexpectedByte = ($0) => new UnexpectedByte($0);
class UnableToDecode extends CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
function do_parse(json, decoder) {
  return try$(decode(json), (dynamic_value) => {
    let _pipe = run(dynamic_value, decoder);
    return map_error(_pipe, (var0) => {
      return new UnableToDecode(var0);
    });
  });
}
function parse2(json, decoder) {
  return do_parse(json, decoder);
}
function to_string2(json) {
  return json_to_string(json);
}
function string4(input) {
  return identity2(input);
}
function bool2(input) {
  return identity2(input);
}
function int3(input) {
  return identity2(input);
}
function null$() {
  return do_null();
}
function nullable(input, inner_type) {
  if (input instanceof Some) {
    let value = input[0];
    return inner_type(value);
  } else {
    return null$();
  }
}
function object2(entries) {
  return object(entries);
}

// build/dev/javascript/gleam_stdlib/gleam/uri.mjs
class Uri extends CustomType {
  constructor(scheme, userinfo, host, port, path, query, fragment) {
    super();
    this.scheme = scheme;
    this.userinfo = userinfo;
    this.host = host;
    this.port = port;
    this.path = path;
    this.query = query;
    this.fragment = fragment;
  }
}
var empty = /* @__PURE__ */ new Uri(Option$None$const, Option$None$const, Option$None$const, Option$None$const, "", Option$None$const, Option$None$const);
function parse_fragment(rest, pieces) {
  return new Ok2(new Uri(pieces.scheme, pieces.userinfo, pieces.host, pieces.port, pieces.path, pieces.query, new Some(rest)));
}
function parse_query_with_question_mark_loop(loop$original, loop$uri_string, loop$pieces, loop$size) {
  while (true) {
    let original = loop$original;
    let uri_string = loop$uri_string;
    let pieces = loop$pieces;
    let size2 = loop$size;
    if (uri_string.charCodeAt(0) === 35) {
      if (size2 === 0) {
        let rest = uri_string.slice(1);
        return parse_fragment(rest, pieces);
      } else {
        let rest$1 = uri_string.slice(1);
        let query = string_codeunit_slice(original, 0, size2);
        let pieces$1 = new Uri(pieces.scheme, pieces.userinfo, pieces.host, pieces.port, pieces.path, new Some(query), pieces.fragment);
        return parse_fragment(rest$1, pieces$1);
      }
    } else if (uri_string === "") {
      return new Ok2(new Uri(pieces.scheme, pieces.userinfo, pieces.host, pieces.port, pieces.path, new Some(original), pieces.fragment));
    } else {
      let $ = pop_codeunit(uri_string);
      let rest = $[1];
      loop$original = original;
      loop$uri_string = rest;
      loop$pieces = pieces;
      loop$size = size2 + 1;
    }
  }
}
function parse_query_with_question_mark(uri_string, pieces) {
  return parse_query_with_question_mark_loop(uri_string, uri_string, pieces, 0);
}
function parse_path_loop(loop$original, loop$uri_string, loop$pieces, loop$size) {
  while (true) {
    let original = loop$original;
    let uri_string = loop$uri_string;
    let pieces = loop$pieces;
    let size2 = loop$size;
    let $ = uri_string.charCodeAt(0);
    if ($ === 63) {
      let rest = uri_string.slice(1);
      let path = string_codeunit_slice(original, 0, size2);
      let pieces$1 = new Uri(pieces.scheme, pieces.userinfo, pieces.host, pieces.port, path, pieces.query, pieces.fragment);
      return parse_query_with_question_mark(rest, pieces$1);
    } else if ($ === 35) {
      let rest = uri_string.slice(1);
      let path = string_codeunit_slice(original, 0, size2);
      let pieces$1 = new Uri(pieces.scheme, pieces.userinfo, pieces.host, pieces.port, path, pieces.query, pieces.fragment);
      return parse_fragment(rest, pieces$1);
    } else if (uri_string === "") {
      return new Ok2(new Uri(pieces.scheme, pieces.userinfo, pieces.host, pieces.port, original, pieces.query, pieces.fragment));
    } else {
      let $1 = pop_codeunit(uri_string);
      let rest = $1[1];
      loop$original = original;
      loop$uri_string = rest;
      loop$pieces = pieces;
      loop$size = size2 + 1;
    }
  }
}
function parse_path(uri_string, pieces) {
  return parse_path_loop(uri_string, uri_string, pieces, 0);
}
function parse_port_loop(loop$uri_string, loop$pieces, loop$port) {
  while (true) {
    let uri_string = loop$uri_string;
    let pieces = loop$pieces;
    let port = loop$port;
    let $ = uri_string.charCodeAt(0);
    if ($ === 48) {
      let rest = uri_string.slice(1);
      loop$uri_string = rest;
      loop$pieces = pieces;
      loop$port = port * 10;
    } else if ($ === 49) {
      let rest = uri_string.slice(1);
      loop$uri_string = rest;
      loop$pieces = pieces;
      loop$port = port * 10 + 1;
    } else if ($ === 50) {
      let rest = uri_string.slice(1);
      loop$uri_string = rest;
      loop$pieces = pieces;
      loop$port = port * 10 + 2;
    } else if ($ === 51) {
      let rest = uri_string.slice(1);
      loop$uri_string = rest;
      loop$pieces = pieces;
      loop$port = port * 10 + 3;
    } else if ($ === 52) {
      let rest = uri_string.slice(1);
      loop$uri_string = rest;
      loop$pieces = pieces;
      loop$port = port * 10 + 4;
    } else if ($ === 53) {
      let rest = uri_string.slice(1);
      loop$uri_string = rest;
      loop$pieces = pieces;
      loop$port = port * 10 + 5;
    } else if ($ === 54) {
      let rest = uri_string.slice(1);
      loop$uri_string = rest;
      loop$pieces = pieces;
      loop$port = port * 10 + 6;
    } else if ($ === 55) {
      let rest = uri_string.slice(1);
      loop$uri_string = rest;
      loop$pieces = pieces;
      loop$port = port * 10 + 7;
    } else if ($ === 56) {
      let rest = uri_string.slice(1);
      loop$uri_string = rest;
      loop$pieces = pieces;
      loop$port = port * 10 + 8;
    } else if ($ === 57) {
      let rest = uri_string.slice(1);
      loop$uri_string = rest;
      loop$pieces = pieces;
      loop$port = port * 10 + 9;
    } else if ($ === 63) {
      let rest = uri_string.slice(1);
      let pieces$1 = new Uri(pieces.scheme, pieces.userinfo, pieces.host, new Some(port), pieces.path, pieces.query, pieces.fragment);
      return parse_query_with_question_mark(rest, pieces$1);
    } else if ($ === 35) {
      let rest = uri_string.slice(1);
      let pieces$1 = new Uri(pieces.scheme, pieces.userinfo, pieces.host, new Some(port), pieces.path, pieces.query, pieces.fragment);
      return parse_fragment(rest, pieces$1);
    } else if ($ === 47) {
      let pieces$1 = new Uri(pieces.scheme, pieces.userinfo, pieces.host, new Some(port), pieces.path, pieces.query, pieces.fragment);
      return parse_path(uri_string, pieces$1);
    } else if (uri_string === "") {
      return new Ok2(new Uri(pieces.scheme, pieces.userinfo, pieces.host, new Some(port), pieces.path, pieces.query, pieces.fragment));
    } else {
      return new Error2(undefined);
    }
  }
}
function parse_port(uri_string, pieces) {
  let $ = uri_string.charCodeAt(0);
  if (uri_string.startsWith(":0")) {
    let rest = uri_string.slice(2);
    return parse_port_loop(rest, pieces, 0);
  } else if (uri_string.startsWith(":1")) {
    let rest = uri_string.slice(2);
    return parse_port_loop(rest, pieces, 1);
  } else if (uri_string.startsWith(":2")) {
    let rest = uri_string.slice(2);
    return parse_port_loop(rest, pieces, 2);
  } else if (uri_string.startsWith(":3")) {
    let rest = uri_string.slice(2);
    return parse_port_loop(rest, pieces, 3);
  } else if (uri_string.startsWith(":4")) {
    let rest = uri_string.slice(2);
    return parse_port_loop(rest, pieces, 4);
  } else if (uri_string.startsWith(":5")) {
    let rest = uri_string.slice(2);
    return parse_port_loop(rest, pieces, 5);
  } else if (uri_string.startsWith(":6")) {
    let rest = uri_string.slice(2);
    return parse_port_loop(rest, pieces, 6);
  } else if (uri_string.startsWith(":7")) {
    let rest = uri_string.slice(2);
    return parse_port_loop(rest, pieces, 7);
  } else if (uri_string.startsWith(":8")) {
    let rest = uri_string.slice(2);
    return parse_port_loop(rest, pieces, 8);
  } else if (uri_string.startsWith(":9")) {
    let rest = uri_string.slice(2);
    return parse_port_loop(rest, pieces, 9);
  } else if (uri_string === ":") {
    return new Ok2(pieces);
  } else if (uri_string === "") {
    return new Ok2(pieces);
  } else if ($ === 63) {
    let rest = uri_string.slice(1);
    return parse_query_with_question_mark(rest, pieces);
  } else if (uri_string.startsWith(":?")) {
    let rest = uri_string.slice(2);
    return parse_query_with_question_mark(rest, pieces);
  } else if ($ === 35) {
    let rest = uri_string.slice(1);
    return parse_fragment(rest, pieces);
  } else if (uri_string.startsWith(":#")) {
    let rest = uri_string.slice(2);
    return parse_fragment(rest, pieces);
  } else if ($ === 47) {
    return parse_path(uri_string, pieces);
  } else if ($ === 58) {
    let rest = uri_string.slice(1);
    if (rest.charCodeAt(0) === 47) {
      return parse_path(rest, pieces);
    } else {
      return new Error2(undefined);
    }
  } else {
    return new Error2(undefined);
  }
}
function parse_host_outside_of_brackets_loop(loop$original, loop$uri_string, loop$pieces, loop$size) {
  while (true) {
    let original = loop$original;
    let uri_string = loop$uri_string;
    let pieces = loop$pieces;
    let size2 = loop$size;
    let $ = uri_string.charCodeAt(0);
    if (uri_string === "") {
      return new Ok2(new Uri(pieces.scheme, pieces.userinfo, new Some(original), pieces.port, pieces.path, pieces.query, pieces.fragment));
    } else if ($ === 58) {
      let host = string_codeunit_slice(original, 0, size2);
      let pieces$1 = new Uri(pieces.scheme, pieces.userinfo, new Some(host), pieces.port, pieces.path, pieces.query, pieces.fragment);
      return parse_port(uri_string, pieces$1);
    } else if ($ === 47) {
      let host = string_codeunit_slice(original, 0, size2);
      let pieces$1 = new Uri(pieces.scheme, pieces.userinfo, new Some(host), pieces.port, pieces.path, pieces.query, pieces.fragment);
      return parse_path(uri_string, pieces$1);
    } else if ($ === 63) {
      let rest = uri_string.slice(1);
      let host = string_codeunit_slice(original, 0, size2);
      let pieces$1 = new Uri(pieces.scheme, pieces.userinfo, new Some(host), pieces.port, pieces.path, pieces.query, pieces.fragment);
      return parse_query_with_question_mark(rest, pieces$1);
    } else if ($ === 35) {
      let rest = uri_string.slice(1);
      let host = string_codeunit_slice(original, 0, size2);
      let pieces$1 = new Uri(pieces.scheme, pieces.userinfo, new Some(host), pieces.port, pieces.path, pieces.query, pieces.fragment);
      return parse_fragment(rest, pieces$1);
    } else {
      let $1 = pop_codeunit(uri_string);
      let rest = $1[1];
      loop$original = original;
      loop$uri_string = rest;
      loop$pieces = pieces;
      loop$size = size2 + 1;
    }
  }
}
function parse_host_outside_of_brackets(uri_string, pieces) {
  return parse_host_outside_of_brackets_loop(uri_string, uri_string, pieces, 0);
}
function is_valid_host_within_brackets_char(char) {
  return 48 >= char && char <= 57 || 65 >= char && char <= 90 || 97 >= char && char <= 122 || char === 58 || char === 46;
}
function parse_host_within_brackets_loop(loop$original, loop$uri_string, loop$pieces, loop$size) {
  while (true) {
    let original = loop$original;
    let uri_string = loop$uri_string;
    let pieces = loop$pieces;
    let size2 = loop$size;
    let $ = uri_string.charCodeAt(0);
    if (uri_string === "") {
      return new Ok2(new Uri(pieces.scheme, pieces.userinfo, new Some(uri_string), pieces.port, pieces.path, pieces.query, pieces.fragment));
    } else if ($ === 93) {
      if (size2 === 0) {
        let rest = uri_string.slice(1);
        return parse_port(rest, pieces);
      } else {
        let rest$1 = uri_string.slice(1);
        let host = string_codeunit_slice(original, 0, size2 + 1);
        let pieces$1 = new Uri(pieces.scheme, pieces.userinfo, new Some(host), pieces.port, pieces.path, pieces.query, pieces.fragment);
        return parse_port(rest$1, pieces$1);
      }
    } else if ($ === 47) {
      if (size2 === 0) {
        return parse_path(uri_string, pieces);
      } else {
        let host = string_codeunit_slice(original, 0, size2);
        let pieces$1 = new Uri(pieces.scheme, pieces.userinfo, new Some(host), pieces.port, pieces.path, pieces.query, pieces.fragment);
        return parse_path(uri_string, pieces$1);
      }
    } else if ($ === 63) {
      if (size2 === 0) {
        let rest = uri_string.slice(1);
        return parse_query_with_question_mark(rest, pieces);
      } else {
        let rest$1 = uri_string.slice(1);
        let host = string_codeunit_slice(original, 0, size2);
        let pieces$1 = new Uri(pieces.scheme, pieces.userinfo, new Some(host), pieces.port, pieces.path, pieces.query, pieces.fragment);
        return parse_query_with_question_mark(rest$1, pieces$1);
      }
    } else if ($ === 35) {
      if (size2 === 0) {
        let rest = uri_string.slice(1);
        return parse_fragment(rest, pieces);
      } else {
        let rest$1 = uri_string.slice(1);
        let host = string_codeunit_slice(original, 0, size2);
        let pieces$1 = new Uri(pieces.scheme, pieces.userinfo, new Some(host), pieces.port, pieces.path, pieces.query, pieces.fragment);
        return parse_fragment(rest$1, pieces$1);
      }
    } else {
      let $1 = pop_codeunit(uri_string);
      let char = $1[0];
      let rest = $1[1];
      let $2 = is_valid_host_within_brackets_char(char);
      if ($2) {
        loop$original = original;
        loop$uri_string = rest;
        loop$pieces = pieces;
        loop$size = size2 + 1;
      } else {
        return parse_host_outside_of_brackets_loop(original, original, pieces, 0);
      }
    }
  }
}
function parse_host_within_brackets(uri_string, pieces) {
  return parse_host_within_brackets_loop(uri_string, uri_string, pieces, 0);
}
function parse_host(uri_string, pieces) {
  let $ = uri_string.charCodeAt(0);
  if ($ === 91) {
    return parse_host_within_brackets(uri_string, pieces);
  } else if ($ === 58) {
    let pieces$1 = new Uri(pieces.scheme, pieces.userinfo, new Some(""), pieces.port, pieces.path, pieces.query, pieces.fragment);
    return parse_port(uri_string, pieces$1);
  } else if (uri_string === "") {
    return new Ok2(new Uri(pieces.scheme, pieces.userinfo, new Some(""), pieces.port, pieces.path, pieces.query, pieces.fragment));
  } else {
    return parse_host_outside_of_brackets(uri_string, pieces);
  }
}
function parse_userinfo_loop(loop$original, loop$uri_string, loop$pieces, loop$size) {
  while (true) {
    let original = loop$original;
    let uri_string = loop$uri_string;
    let pieces = loop$pieces;
    let size2 = loop$size;
    let $ = uri_string.charCodeAt(0);
    if ($ === 64) {
      if (size2 === 0) {
        let rest = uri_string.slice(1);
        return parse_host(rest, pieces);
      } else {
        let rest$1 = uri_string.slice(1);
        let userinfo = string_codeunit_slice(original, 0, size2);
        let pieces$1 = new Uri(pieces.scheme, new Some(userinfo), pieces.host, pieces.port, pieces.path, pieces.query, pieces.fragment);
        return parse_host(rest$1, pieces$1);
      }
    } else if (uri_string === "") {
      return parse_host(original, pieces);
    } else if ($ === 47) {
      return parse_host(original, pieces);
    } else if ($ === 63) {
      return parse_host(original, pieces);
    } else if ($ === 35) {
      return parse_host(original, pieces);
    } else {
      let $1 = pop_codeunit(uri_string);
      let rest = $1[1];
      loop$original = original;
      loop$uri_string = rest;
      loop$pieces = pieces;
      loop$size = size2 + 1;
    }
  }
}
function parse_authority_pieces(string5, pieces) {
  return parse_userinfo_loop(string5, string5, pieces, 0);
}
function parse_authority_with_slashes(uri_string, pieces) {
  if (uri_string === "//") {
    return new Ok2(new Uri(pieces.scheme, pieces.userinfo, new Some(""), pieces.port, pieces.path, pieces.query, pieces.fragment));
  } else if (uri_string.startsWith("//")) {
    let rest = uri_string.slice(2);
    return parse_authority_pieces(rest, pieces);
  } else {
    return parse_path(uri_string, pieces);
  }
}
function parse_scheme_loop(loop$original, loop$uri_string, loop$pieces, loop$size) {
  while (true) {
    let original = loop$original;
    let uri_string = loop$uri_string;
    let pieces = loop$pieces;
    let size2 = loop$size;
    let $ = uri_string.charCodeAt(0);
    if ($ === 47) {
      if (size2 === 0) {
        return parse_authority_with_slashes(uri_string, pieces);
      } else {
        let scheme = string_codeunit_slice(original, 0, size2);
        let pieces$1 = new Uri(new Some(lowercase(scheme)), pieces.userinfo, pieces.host, pieces.port, pieces.path, pieces.query, pieces.fragment);
        return parse_authority_with_slashes(uri_string, pieces$1);
      }
    } else if ($ === 63) {
      if (size2 === 0) {
        let rest = uri_string.slice(1);
        return parse_query_with_question_mark(rest, pieces);
      } else {
        let rest$1 = uri_string.slice(1);
        let scheme = string_codeunit_slice(original, 0, size2);
        let pieces$1 = new Uri(new Some(lowercase(scheme)), pieces.userinfo, pieces.host, pieces.port, pieces.path, pieces.query, pieces.fragment);
        return parse_query_with_question_mark(rest$1, pieces$1);
      }
    } else if ($ === 35) {
      if (size2 === 0) {
        let rest = uri_string.slice(1);
        return parse_fragment(rest, pieces);
      } else {
        let rest$1 = uri_string.slice(1);
        let scheme = string_codeunit_slice(original, 0, size2);
        let pieces$1 = new Uri(new Some(lowercase(scheme)), pieces.userinfo, pieces.host, pieces.port, pieces.path, pieces.query, pieces.fragment);
        return parse_fragment(rest$1, pieces$1);
      }
    } else if ($ === 58) {
      if (size2 === 0) {
        return new Error2(undefined);
      } else {
        let rest = uri_string.slice(1);
        let scheme = string_codeunit_slice(original, 0, size2);
        let pieces$1 = new Uri(new Some(lowercase(scheme)), pieces.userinfo, pieces.host, pieces.port, pieces.path, pieces.query, pieces.fragment);
        return parse_authority_with_slashes(rest, pieces$1);
      }
    } else if (uri_string === "") {
      return new Ok2(new Uri(pieces.scheme, pieces.userinfo, pieces.host, pieces.port, original, pieces.query, pieces.fragment));
    } else {
      let $1 = pop_codeunit(uri_string);
      let rest = $1[1];
      loop$original = original;
      loop$uri_string = rest;
      loop$pieces = pieces;
      loop$size = size2 + 1;
    }
  }
}
function parse3(uri_string) {
  return parse_scheme_loop(uri_string, uri_string, empty, 0);
}
function remove_dot_segments_loop(loop$input, loop$accumulator) {
  while (true) {
    let input = loop$input;
    let accumulator = loop$accumulator;
    if (input instanceof Empty) {
      return reverse(accumulator);
    } else {
      let segment = input.head;
      let rest = input.tail;
      let _block;
      if (segment === "") {
        _block = accumulator;
      } else if (segment === ".") {
        _block = accumulator;
      } else if (segment === "..") {
        if (accumulator instanceof Empty) {
          _block = accumulator;
        } else {
          let accumulator$12 = accumulator.tail;
          _block = accumulator$12;
        }
      } else {
        let segment$1 = segment;
        let accumulator$12 = accumulator;
        _block = prepend(segment$1, accumulator$12);
      }
      let accumulator$1 = _block;
      loop$input = rest;
      loop$accumulator = accumulator$1;
    }
  }
}
function remove_dot_segments(input) {
  return remove_dot_segments_loop(input, List$Empty$const);
}
function path_segments(path) {
  return remove_dot_segments(split2(path, "/"));
}
function to_string3(uri) {
  let _block;
  let $ = uri.fragment;
  if ($ instanceof Some) {
    let fragment = $[0];
    _block = prepend("#", prepend(fragment, List$Empty$const));
  } else {
    _block = List$Empty$const;
  }
  let parts = _block;
  let _block$1;
  let $1 = uri.query;
  if ($1 instanceof Some) {
    let query = $1[0];
    _block$1 = prepend("?", prepend(query, parts));
  } else {
    _block$1 = parts;
  }
  let parts$1 = _block$1;
  let parts$2 = prepend(uri.path, parts$1);
  let _block$2;
  let $2 = uri.host;
  let $3 = starts_with(uri.path, "/");
  if ($2 instanceof Some && !$3) {
    let host = $2[0];
    if (host !== "") {
      _block$2 = prepend("/", parts$2);
    } else {
      _block$2 = parts$2;
    }
  } else {
    _block$2 = parts$2;
  }
  let parts$3 = _block$2;
  let _block$3;
  let $4 = uri.host;
  let $5 = uri.port;
  if ($4 instanceof Some && $5 instanceof Some) {
    let port = $5[0];
    _block$3 = prepend(":", prepend(to_string(port), parts$3));
  } else {
    _block$3 = parts$3;
  }
  let parts$4 = _block$3;
  let _block$4;
  let $6 = uri.scheme;
  let $7 = uri.userinfo;
  let $8 = uri.host;
  if ($6 instanceof Some) {
    if ($7 instanceof Some) {
      if ($8 instanceof Some) {
        let s = $6[0];
        let u = $7[0];
        let h = $8[0];
        _block$4 = prepend(s, prepend("://", prepend(u, prepend("@", prepend(h, parts$4)))));
      } else {
        let s = $6[0];
        _block$4 = prepend(s, prepend(":", parts$4));
      }
    } else if ($8 instanceof Some) {
      let s = $6[0];
      let h = $8[0];
      _block$4 = prepend(s, prepend("://", prepend(h, parts$4)));
    } else {
      let s = $6[0];
      _block$4 = prepend(s, prepend(":", parts$4));
    }
  } else if ($7 instanceof None && $8 instanceof Some) {
    let h = $8[0];
    _block$4 = prepend("//", prepend(h, parts$4));
  } else {
    _block$4 = parts$4;
  }
  let parts$5 = _block$4;
  return concat2(parts$5);
}
// build/dev/javascript/gleam_erlang/gleam/erlang/process.mjs
class Normal extends CustomType {
}
var ExitReason$Normal$const = new Normal;
class Killed extends CustomType {
}
var ExitReason$Killed$const = new Killed;
class Anything extends CustomType {
}
var AnythingSelectorTag$Anything$const = new Anything;

class Process extends CustomType {
}
var ProcessMonitorFlag$Process$const = new Process;
class TimerNotFound extends CustomType {
}
var Cancelled$TimerNotFound$const = new TimerNotFound;
class Kill extends CustomType {
}
var KillFlag$Kill$const = new Kill;
// build/dev/javascript/gleam_otp/gleam/otp/system.mjs
class Running extends CustomType {
}
var Mode$Running$const = new Running;
class Suspended extends CustomType {
}
var Mode$Suspended$const = new Suspended;
class NoDebug extends CustomType {
}
var DebugOption$NoDebug$const = new NoDebug;

// build/dev/javascript/gleam_otp/gleam/otp/actor.mjs
class InitTimeout extends CustomType {
}
var StartError$InitTimeout$const = new InitTimeout;

// build/dev/javascript/gleam_otp/gleam/otp/supervision.mjs
class Permanent extends CustomType {
}
var Restart$Permanent$const = new Permanent;
class Transient extends CustomType {
}
var Restart$Transient$const = new Transient;
class Temporary extends CustomType {
}
var Restart$Temporary$const = new Temporary;
class Supervisor extends CustomType {
}
var ChildType$Supervisor$const = new Supervisor;

// build/dev/javascript/gleam_otp/gleam/otp/factory_supervisor.mjs
class SimpleOneForOne extends CustomType {
}
var Strategy$SimpleOneForOne$const = new SimpleOneForOne;

// build/dev/javascript/gleam_stdlib/gleam/function.mjs
function identity3(x) {
  return x;
}
// build/dev/javascript/houdini/houdini.ffi.mjs
function escape(string5) {
  return string5.replaceAll(/[><&"']/g, (replaced) => {
    switch (replaced) {
      case ">":
        return "&gt;";
      case "<":
        return "&lt;";
      case "'":
        return "&#39;";
      case "&":
        return "&amp;";
      case '"':
        return "&quot;";
      default:
        return replaced;
    }
  });
}

// build/dev/javascript/lustre/lustre/internals/constants.mjs
var empty_list = List$Empty$const;
var error_nil = /* @__PURE__ */ new Error2(undefined);
function singleton_list(item) {
  return prepend(item, empty_list);
}

// build/dev/javascript/lustre/lustre/vdom/vattr.ffi.mjs
var GT = /* @__PURE__ */ Order$Gt();
var LT = /* @__PURE__ */ Order$Lt();
var EQ = /* @__PURE__ */ Order$Eq();
function compare3(a, b) {
  if (a.name === b.name) {
    return EQ;
  } else if (a.name < b.name) {
    return LT;
  } else {
    return GT;
  }
}

// build/dev/javascript/lustre/lustre/vdom/vattr.mjs
class Attribute extends CustomType {
  constructor(kind, name, value) {
    super();
    this.kind = kind;
    this.name = name;
    this.value = value;
  }
}
class Property extends CustomType {
  constructor(kind, name, value) {
    super();
    this.kind = kind;
    this.name = name;
    this.value = value;
  }
}
class Event2 extends CustomType {
  constructor(kind, name, handler, include, prevent_default, stop_propagation, debounce, throttle) {
    super();
    this.kind = kind;
    this.name = name;
    this.handler = handler;
    this.include = include;
    this.prevent_default = prevent_default;
    this.stop_propagation = stop_propagation;
    this.debounce = debounce;
    this.throttle = throttle;
  }
}
class Handler extends CustomType {
  constructor(prevent_default, stop_propagation, message) {
    super();
    this.prevent_default = prevent_default;
    this.stop_propagation = stop_propagation;
    this.message = message;
  }
}
class Never extends CustomType {
  constructor(kind) {
    super();
    this.kind = kind;
  }
}
class Always extends CustomType {
  constructor(kind) {
    super();
    this.kind = kind;
  }
}
var attribute_kind = 0;
var property_kind = 1;
var event_kind = 2;
var never_kind = 0;
var never = /* @__PURE__ */ new Never(never_kind);
var always_kind = 2;
var always = /* @__PURE__ */ new Always(always_kind);
function attribute(name, value) {
  return new Attribute(attribute_kind, name, value);
}
function property(name, value) {
  return new Property(property_kind, name, value);
}
function event(name, handler, include, prevent_default, stop_propagation, debounce, throttle) {
  return new Event2(event_kind, name, handler, include, prevent_default, stop_propagation, debounce, throttle);
}
function merge(loop$attributes, loop$merged) {
  while (true) {
    let attributes = loop$attributes;
    let merged = loop$merged;
    if (attributes instanceof Empty) {
      return merged;
    } else {
      let $ = attributes.head;
      if ($ instanceof Attribute) {
        let $1 = $.name;
        if ($1 === "") {
          let rest = attributes.tail;
          loop$attributes = rest;
          loop$merged = merged;
        } else if ($1 === "class") {
          let $2 = $.value;
          if ($2 === "") {
            let rest = attributes.tail;
            loop$attributes = rest;
            loop$merged = merged;
          } else {
            let $3 = attributes.tail;
            if ($3 instanceof Empty) {
              let attribute$1 = $;
              let rest = $3;
              loop$attributes = rest;
              loop$merged = prepend(attribute$1, merged);
            } else {
              let $4 = $3.head;
              if ($4 instanceof Attribute && $4.name === "class") {
                let kind = $.kind;
                let class1 = $2;
                let rest = $3.tail;
                let class2 = $4.value;
                let value = class1 + " " + class2;
                let attribute$1 = new Attribute(kind, "class", value);
                loop$attributes = prepend(attribute$1, rest);
                loop$merged = merged;
              } else {
                let attribute$1 = $;
                let rest = $3;
                loop$attributes = rest;
                loop$merged = prepend(attribute$1, merged);
              }
            }
          }
        } else if ($1 === "style") {
          let $2 = $.value;
          if ($2 === "") {
            let rest = attributes.tail;
            loop$attributes = rest;
            loop$merged = merged;
          } else {
            let $3 = attributes.tail;
            if ($3 instanceof Empty) {
              let attribute$1 = $;
              let rest = $3;
              loop$attributes = rest;
              loop$merged = prepend(attribute$1, merged);
            } else {
              let $4 = $3.head;
              if ($4 instanceof Attribute && $4.name === "style") {
                let kind = $.kind;
                let style1 = $2;
                let rest = $3.tail;
                let style2 = $4.value;
                let value = style1 + ";" + style2;
                let attribute$1 = new Attribute(kind, "style", value);
                loop$attributes = prepend(attribute$1, rest);
                loop$merged = merged;
              } else {
                let attribute$1 = $;
                let rest = $3;
                loop$attributes = rest;
                loop$merged = prepend(attribute$1, merged);
              }
            }
          }
        } else {
          let attribute$1 = $;
          let rest = attributes.tail;
          loop$attributes = rest;
          loop$merged = prepend(attribute$1, merged);
        }
      } else {
        let attribute$1 = $;
        let rest = attributes.tail;
        loop$attributes = rest;
        loop$merged = prepend(attribute$1, merged);
      }
    }
  }
}
function prepare(attributes) {
  if (attributes instanceof Empty) {
    return attributes;
  } else if (attributes.tail instanceof Empty) {
    return attributes;
  } else {
    let _pipe = attributes;
    let _pipe$1 = sort(_pipe, (a, b) => {
      return compare3(b, a);
    });
    return merge(_pipe$1, empty_list);
  }
}

// build/dev/javascript/lustre/lustre/attribute.mjs
function attribute2(name, value) {
  return attribute(name, value);
}
function property2(name, value) {
  return property(name, value);
}
function boolean_attribute(name, value) {
  if (value) {
    return attribute2(name, "");
  } else {
    return property2(name, bool2(false));
  }
}
function class$(name) {
  return attribute2("class", name);
}
function none() {
  return class$("");
}
function id(value) {
  return attribute2("id", value);
}
function href(url) {
  return attribute2("href", url);
}
function target(value) {
  return attribute2("target", value);
}
function rel(value) {
  return attribute2("rel", value);
}
function alt(text) {
  return attribute2("alt", text);
}
function src(url) {
  return attribute2("src", url);
}
function method(http_method) {
  return attribute2("method", http_method);
}
function accept(values3) {
  return attribute2("accept", join(values3, ","));
}
function disabled(is_disabled) {
  return boolean_attribute("disabled", is_disabled);
}
function for$(id2) {
  return attribute2("for", id2);
}
function maxlength(length4) {
  return attribute2("maxlength", to_string(length4));
}
function minlength(length4) {
  return attribute2("minlength", to_string(length4));
}
function name(element_name) {
  return attribute2("name", element_name);
}
function placeholder(text) {
  return attribute2("placeholder", text);
}
function required(is_required) {
  return boolean_attribute("required", is_required);
}
function rows(value) {
  return attribute2("rows", to_string(value));
}
function type_(control_type) {
  return attribute2("type", control_type);
}
function value(control_value) {
  return attribute2("value", control_value);
}
function aria(name2, value2) {
  return attribute2("aria-" + name2, value2);
}
function aria_invalid(value2) {
  return aria("invalid", value2);
}

// build/dev/javascript/lustre/lustre/effect.mjs
class Effect extends CustomType {
  constructor(synchronous, before_paint, after_paint) {
    super();
    this.synchronous = synchronous;
    this.before_paint = before_paint;
    this.after_paint = after_paint;
  }
}

class Actions extends CustomType {
  constructor(dispatch, emit, select, root, provide, subscribe, unsubscribe) {
    super();
    this.dispatch = dispatch;
    this.emit = emit;
    this.select = select;
    this.root = root;
    this.provide = provide;
    this.subscribe = subscribe;
    this.unsubscribe = unsubscribe;
  }
}
var empty2 = /* @__PURE__ */ new Effect(empty_list, empty_list, empty_list);
function none2() {
  return empty2;
}
function from2(effect) {
  let task = (actions) => {
    let dispatch = actions.dispatch;
    return effect(dispatch);
  };
  return new Effect(singleton_list(task), empty2.before_paint, empty2.after_paint);
}
function batch(effects) {
  return fold2(effects, empty2, (acc, eff) => {
    return new Effect(fold2(eff.synchronous, acc.synchronous, prepend2), fold2(eff.before_paint, acc.before_paint, prepend2), fold2(eff.after_paint, acc.after_paint, prepend2));
  });
}
function do_comap_select(_, _1, _2) {
  return;
}
function do_comap_actions(actions, f) {
  return new Actions((message) => {
    return actions.dispatch(f(message));
  }, actions.emit, (selector) => {
    return do_comap_select(actions, selector, f);
  }, actions.root, actions.provide, (name2, decoder) => {
    return actions.subscribe(name2, map3(decoder, f));
  }, actions.unsubscribe);
}
function do_map(effects, f) {
  return map2(effects, (effect) => {
    return (actions) => {
      return effect(do_comap_actions(actions, f));
    };
  });
}
function map8(effect, f) {
  return new Effect(do_map(effect.synchronous, f), do_map(effect.before_paint, f), do_map(effect.after_paint, f));
}
function perform(effect, dispatch, emit, select, root, provide, subscribe, unsubscribe) {
  let actions = new Actions(dispatch, emit, select, root, provide, subscribe, unsubscribe);
  return each(effect.synchronous, (run2) => {
    return run2(actions);
  });
}

// build/dev/javascript/lustre/lustre/internals/mutable_map.ffi.mjs
function empty3() {
  return null;
}
function get2(map9, key) {
  return map9?.get(key);
}
function get_or_compute(map9, key, compute) {
  return map9?.get(key) ?? compute();
}
function has_key(map9, key) {
  return map9 && map9.has(key);
}
function insert2(map9, key, value2) {
  map9 ??= new Map;
  map9.set(key, value2);
  return map9;
}
function remove(map9, key) {
  map9?.delete(key);
  return map9;
}

// build/dev/javascript/lustre/lustre/internals/ref.ffi.mjs
function sameValueZero(x, y) {
  if (typeof x === "number" && typeof y === "number") {
    return x === y || x !== x && y !== y;
  }
  return x === y;
}

// build/dev/javascript/lustre/lustre/internals/ref.mjs
function equal_lists(loop$xs, loop$ys) {
  while (true) {
    let xs = loop$xs;
    let ys = loop$ys;
    if (xs instanceof Empty) {
      if (ys instanceof Empty) {
        return true;
      } else {
        return false;
      }
    } else if (ys instanceof Empty) {
      return false;
    } else {
      let x = xs.head;
      let xs$1 = xs.tail;
      let y = ys.head;
      let ys$1 = ys.tail;
      let $ = sameValueZero(x, y);
      if ($) {
        loop$xs = xs$1;
        loop$ys = ys$1;
      } else {
        return $;
      }
    }
  }
}

// build/dev/javascript/lustre/lustre/vdom/vnode.mjs
class Fragment extends CustomType {
  constructor(kind, key, children, keyed_children) {
    super();
    this.kind = kind;
    this.key = key;
    this.children = children;
    this.keyed_children = keyed_children;
  }
}
class Element2 extends CustomType {
  constructor(kind, key, namespace, tag, attributes, children, keyed_children, self_closing, void$) {
    super();
    this.kind = kind;
    this.key = key;
    this.namespace = namespace;
    this.tag = tag;
    this.attributes = attributes;
    this.children = children;
    this.keyed_children = keyed_children;
    this.self_closing = self_closing;
    this.void = void$;
  }
}
class Text extends CustomType {
  constructor(kind, key, content) {
    super();
    this.kind = kind;
    this.key = key;
    this.content = content;
  }
}
class UnsafeInnerHtml extends CustomType {
  constructor(kind, key, namespace, tag, attributes, inner_html) {
    super();
    this.kind = kind;
    this.key = key;
    this.namespace = namespace;
    this.tag = tag;
    this.attributes = attributes;
    this.inner_html = inner_html;
  }
}
class Map2 extends CustomType {
  constructor(kind, key, mapper, child) {
    super();
    this.kind = kind;
    this.key = key;
    this.mapper = mapper;
    this.child = child;
  }
}
class Memo extends CustomType {
  constructor(kind, key, dependencies, view) {
    super();
    this.kind = kind;
    this.key = key;
    this.dependencies = dependencies;
    this.view = view;
  }
}
var fragment_kind = 0;
var element_kind = 1;
var text_kind = 2;
var unsafe_inner_html_kind = 3;
var map_kind = 4;
var memo_kind = 5;
function fragment(key, children, keyed_children) {
  return new Fragment(fragment_kind, key, children, keyed_children);
}
function element(key, namespace, tag, attributes, children, keyed_children, self_closing, void$) {
  return new Element2(element_kind, key, namespace, tag, prepare(attributes), children, keyed_children, self_closing, void$);
}
function is_void_html_element(tag, namespace) {
  if (namespace === "") {
    if (tag === "area") {
      return true;
    } else if (tag === "base") {
      return true;
    } else if (tag === "br") {
      return true;
    } else if (tag === "col") {
      return true;
    } else if (tag === "embed") {
      return true;
    } else if (tag === "hr") {
      return true;
    } else if (tag === "img") {
      return true;
    } else if (tag === "input") {
      return true;
    } else if (tag === "link") {
      return true;
    } else if (tag === "meta") {
      return true;
    } else if (tag === "param") {
      return true;
    } else if (tag === "source") {
      return true;
    } else if (tag === "track") {
      return true;
    } else if (tag === "wbr") {
      return true;
    } else {
      return false;
    }
  } else {
    return false;
  }
}
function text(key, content) {
  return new Text(text_kind, key, content);
}
function map9(element2, mapper) {
  if (element2 instanceof Map2) {
    let child_mapper = element2.mapper;
    return new Map2(map_kind, element2.key, (handler) => {
      return identity3(mapper)(child_mapper(handler));
    }, identity3(element2.child));
  } else {
    return new Map2(map_kind, element2.key, identity3(mapper), identity3(element2));
  }
}
function memo(key, dependencies, view) {
  return new Memo(memo_kind, key, dependencies, view);
}
function to_keyed(key, node) {
  if (node instanceof Fragment) {
    return new Fragment(node.kind, key, node.children, node.keyed_children);
  } else if (node instanceof Element2) {
    return new Element2(node.kind, key, node.namespace, node.tag, node.attributes, node.children, node.keyed_children, node.self_closing, node.void);
  } else if (node instanceof Text) {
    return new Text(node.kind, key, node.content);
  } else if (node instanceof UnsafeInnerHtml) {
    return new UnsafeInnerHtml(node.kind, key, node.namespace, node.tag, node.attributes, node.inner_html);
  } else if (node instanceof Map2) {
    let child = node.child;
    return new Map2(node.kind, key, node.mapper, to_keyed(key, child));
  } else {
    let view = node.view;
    return new Memo(node.kind, key, node.dependencies, () => {
      return to_keyed(key, view());
    });
  }
}

// build/dev/javascript/lustre/lustre/element.mjs
class Html extends CustomType {
}
var DocumentType$Html$const = new Html;

class HeadOnly extends CustomType {
}
var DocumentType$HeadOnly$const = new HeadOnly;

class BodyOnly extends CustomType {
}
var DocumentType$BodyOnly$const = new BodyOnly;

class HeadAndBody extends CustomType {
}
var DocumentType$HeadAndBody$const = new HeadAndBody;

class Other extends CustomType {
}
var DocumentType$Other$const = new Other;
function element2(tag, attributes, children) {
  return element("", "", tag, attributes, children, empty3(), false, is_void_html_element(tag, ""));
}
function namespaced(namespace, tag, attributes, children) {
  return element("", namespace, tag, attributes, children, empty3(), false, is_void_html_element(tag, namespace));
}
function text2(content) {
  return text("", content);
}
function none3() {
  return text("", "");
}
function fragment2(children) {
  return fragment("", children, empty3());
}
function memo2(dependencies, view) {
  return memo("", dependencies, view);
}
function ref(value2) {
  return identity3(value2);
}
function map10(element3, f) {
  return map9(element3, f);
}

// build/dev/javascript/lustre/lustre/element/html.mjs
function text3(content) {
  return text2(content);
}
function h1(attrs, children) {
  return element2("h1", attrs, children);
}
function h2(attrs, children) {
  return element2("h2", attrs, children);
}
function h3(attrs, children) {
  return element2("h3", attrs, children);
}
function nav(attrs, children) {
  return element2("nav", attrs, children);
}
function div(attrs, children) {
  return element2("div", attrs, children);
}
function li(attrs, children) {
  return element2("li", attrs, children);
}
function p(attrs, children) {
  return element2("p", attrs, children);
}
function ul(attrs, children) {
  return element2("ul", attrs, children);
}
function a(attrs, children) {
  return element2("a", attrs, children);
}
function span(attrs, children) {
  return element2("span", attrs, children);
}
function img(attrs) {
  return element2("img", attrs, empty_list);
}
function svg(attrs, children) {
  return namespaced("http://www.w3.org/2000/svg", "svg", attrs, children);
}
function table(attrs, children) {
  return element2("table", attrs, children);
}
function td(attrs, children) {
  return element2("td", attrs, children);
}
function th(attrs, children) {
  return element2("th", attrs, children);
}
function tr(attrs, children) {
  return element2("tr", attrs, children);
}
function button(attrs, children) {
  return element2("button", attrs, children);
}
function form(attrs, children) {
  return element2("form", attrs, children);
}
function input(attrs) {
  return element2("input", attrs, empty_list);
}
function label(attrs, children) {
  return element2("label", attrs, children);
}
function textarea(attrs, content) {
  return element2("textarea", prepend(property2("value", string4(content)), attrs), prepend(text2(content), List$Empty$const));
}

// build/dev/javascript/lustre/lustre/vdom/patch.mjs
class Patch2 extends CustomType {
  constructor(index5, path, removed, changes, children) {
    super();
    this.index = index5;
    this.path = path;
    this.removed = removed;
    this.changes = changes;
    this.children = children;
  }
}
class ReplaceText extends CustomType {
  constructor(kind, content) {
    super();
    this.kind = kind;
    this.content = content;
  }
}
class ReplaceInnerHtml extends CustomType {
  constructor(kind, inner_html) {
    super();
    this.kind = kind;
    this.inner_html = inner_html;
  }
}
class Update extends CustomType {
  constructor(kind, added, removed) {
    super();
    this.kind = kind;
    this.added = added;
    this.removed = removed;
  }
}
class Move extends CustomType {
  constructor(kind, key, before) {
    super();
    this.kind = kind;
    this.key = key;
    this.before = before;
  }
}
class Replace extends CustomType {
  constructor(kind, index5, with$) {
    super();
    this.kind = kind;
    this.index = index5;
    this.with = with$;
  }
}
class Remove extends CustomType {
  constructor(kind, index5) {
    super();
    this.kind = kind;
    this.index = index5;
  }
}
class Insert extends CustomType {
  constructor(kind, children, before) {
    super();
    this.kind = kind;
    this.children = children;
    this.before = before;
  }
}
var replace_text_kind = 0;
var replace_inner_html_kind = 1;
var update_kind = 2;
var move_kind = 3;
var remove_kind = 4;
var replace_kind = 5;
var insert_kind = 6;
function new$3(index5, removed, changes, children) {
  return new Patch2(index5, empty_list, removed, changes, children);
}
function replace_text(content) {
  return new ReplaceText(replace_text_kind, content);
}
function replace_inner_html(inner_html) {
  return new ReplaceInnerHtml(replace_inner_html_kind, inner_html);
}
function update(added, removed) {
  return new Update(update_kind, added, removed);
}
function move(key, before) {
  return new Move(move_kind, key, before);
}
function remove2(index5) {
  return new Remove(remove_kind, index5);
}
function replace2(index5, with$) {
  return new Replace(replace_kind, index5, with$);
}
function insert3(children, before) {
  return new Insert(insert_kind, children, before);
}
function add_parent(child, index5) {
  return new Patch2(index5, prepend(child.index, child.path), child.removed, child.changes, child.children);
}

// build/dev/javascript/lustre/lustre/runtime/transport.mjs
class Mount extends CustomType {
  constructor(kind, open_shadow_root, will_adopt_styles, observed_attributes, observed_properties, requested_contexts, provided_contexts, vdom, memos) {
    super();
    this.kind = kind;
    this.open_shadow_root = open_shadow_root;
    this.will_adopt_styles = will_adopt_styles;
    this.observed_attributes = observed_attributes;
    this.observed_properties = observed_properties;
    this.requested_contexts = requested_contexts;
    this.provided_contexts = provided_contexts;
    this.vdom = vdom;
    this.memos = memos;
  }
}
class Reconcile extends CustomType {
  constructor(kind, patch, memos) {
    super();
    this.kind = kind;
    this.patch = patch;
    this.memos = memos;
  }
}
class Emit extends CustomType {
  constructor(kind, name2, data2) {
    super();
    this.kind = kind;
    this.name = name2;
    this.data = data2;
  }
}
class Provide extends CustomType {
  constructor(kind, key, value2) {
    super();
    this.kind = kind;
    this.key = key;
    this.value = value2;
  }
}
class Subscribe extends CustomType {
  constructor(kind, key) {
    super();
    this.kind = kind;
    this.key = key;
  }
}
class Unsubscribe extends CustomType {
  constructor(kind, key) {
    super();
    this.kind = kind;
    this.key = key;
  }
}
class Batch extends CustomType {
  constructor(kind, messages) {
    super();
    this.kind = kind;
    this.messages = messages;
  }
}
var ServerMessage$isBatch = (value2) => value2 instanceof Batch;
class AttributeChanged extends CustomType {
  constructor(kind, name2, value2) {
    super();
    this.kind = kind;
    this.name = name2;
    this.value = value2;
  }
}
var ServerMessage$isAttributeChanged = (value2) => value2 instanceof AttributeChanged;
class PropertyChanged extends CustomType {
  constructor(kind, name2, value2) {
    super();
    this.kind = kind;
    this.name = name2;
    this.value = value2;
  }
}
var ServerMessage$isPropertyChanged = (value2) => value2 instanceof PropertyChanged;
class EventFired extends CustomType {
  constructor(kind, path, name2, event2) {
    super();
    this.kind = kind;
    this.path = path;
    this.name = name2;
    this.event = event2;
  }
}
var ServerMessage$isEventFired = (value2) => value2 instanceof EventFired;
class ContextProvided extends CustomType {
  constructor(kind, key, value2) {
    super();
    this.kind = kind;
    this.key = key;
    this.value = value2;
  }
}
var ServerMessage$isContextProvided = (value2) => value2 instanceof ContextProvided;
var mount_kind = 0;
var reconcile_kind = 1;
var emit_kind = 2;
var provide_kind = 3;
var subscribe_kind = 4;
var unsubscribe_kind = 5;
function mount(open_shadow_root, will_adopt_styles, observed_attributes, observed_properties, requested_contexts, provided_contexts, vdom, memos) {
  return new Mount(mount_kind, open_shadow_root, will_adopt_styles, observed_attributes, observed_properties, requested_contexts, provided_contexts, vdom, memos);
}
function reconcile(patch, memos) {
  return new Reconcile(reconcile_kind, patch, memos);
}
function emit(name2, data2) {
  return new Emit(emit_kind, name2, data2);
}
function provide(key, value2) {
  return new Provide(provide_kind, key, value2);
}
function subscribe(key) {
  return new Subscribe(subscribe_kind, key);
}
function unsubscribe(key) {
  return new Unsubscribe(unsubscribe_kind, key);
}

// build/dev/javascript/lustre/lustre/vdom/path.mjs
class Root extends CustomType {
}
var Path$Root$const = new Root;

class Key extends CustomType {
  constructor(key, parent) {
    super();
    this.key = key;
    this.parent = parent;
  }
}

class Index extends CustomType {
  constructor(index5, parent) {
    super();
    this.index = index5;
    this.parent = parent;
  }
}

class Subtree extends CustomType {
  constructor(parent) {
    super();
    this.parent = parent;
  }
}
var separator_subtree = "\r";
var separator_element = "\t";
var separator_event = `
`;
var root = Path$Root$const;
function finish_to_string(acc) {
  if (acc instanceof Empty) {
    return "";
  } else {
    let segments = acc.tail;
    return concat2(segments);
  }
}
function do_to_string(loop$full, loop$path, loop$acc) {
  while (true) {
    let full = loop$full;
    let path = loop$path;
    let acc = loop$acc;
    if (path instanceof Root) {
      return finish_to_string(acc);
    } else if (path instanceof Key) {
      let key = path.key;
      let parent = path.parent;
      loop$full = full;
      loop$path = parent;
      loop$acc = prepend(separator_element, prepend(key, acc));
    } else if (path instanceof Index) {
      let index5 = path.index;
      let parent = path.parent;
      let acc$1 = prepend(separator_element, prepend(to_string(index5), acc));
      loop$full = full;
      loop$path = parent;
      loop$acc = acc$1;
    } else if (!full) {
      return finish_to_string(acc);
    } else {
      let parent = path.parent;
      if (acc instanceof Empty) {
        loop$full = full;
        loop$path = parent;
        loop$acc = acc;
      } else {
        let acc$1 = acc.tail;
        loop$full = full;
        loop$path = parent;
        loop$acc = prepend(separator_subtree, acc$1);
      }
    }
  }
}
function to_string5(path) {
  return do_to_string(true, path, empty_list);
}
function do_matches(loop$path, loop$candidates) {
  while (true) {
    let path = loop$path;
    let candidates = loop$candidates;
    if (candidates instanceof Empty) {
      return false;
    } else {
      let candidate = candidates.head;
      let rest = candidates.tail;
      let $ = starts_with(path, candidate);
      if ($) {
        return $;
      } else {
        loop$path = path;
        loop$candidates = rest;
      }
    }
  }
}
function matches(path, candidates) {
  if (candidates instanceof Empty) {
    return false;
  } else {
    return do_matches(to_string5(path), candidates);
  }
}
function split_subtree_path(path) {
  return split2(path, separator_subtree);
}
function add2(parent, index5, key) {
  if (key === "") {
    return new Index(index5, parent);
  } else {
    return new Key(key, parent);
  }
}
function subtree(path) {
  return new Subtree(path);
}
function event2(path, event3) {
  return do_to_string(false, path, prepend(separator_event, prepend(event3, empty_list)));
}
function child(path) {
  return do_to_string(false, path, empty_list);
}

// build/dev/javascript/lustre/lustre/vdom/cache.mjs
class Cache extends CustomType {
  constructor(events, vdoms, old_vdoms, dispatched_paths, next_dispatched_paths) {
    super();
    this.events = events;
    this.vdoms = vdoms;
    this.old_vdoms = old_vdoms;
    this.dispatched_paths = dispatched_paths;
    this.next_dispatched_paths = next_dispatched_paths;
  }
}

class Events extends CustomType {
  constructor(handlers, children) {
    super();
    this.handlers = handlers;
    this.children = children;
  }
}

class Child extends CustomType {
  constructor(mapper, events) {
    super();
    this.mapper = mapper;
    this.events = events;
  }
}

class AddedChildren extends CustomType {
  constructor(handlers, children, vdoms) {
    super();
    this.handlers = handlers;
    this.children = children;
    this.vdoms = vdoms;
  }
}

class DecodedEvent extends CustomType {
  constructor(path, handler) {
    super();
    this.path = path;
    this.handler = handler;
  }
}

class DispatchedEvent extends CustomType {
  constructor(path) {
    super();
    this.path = path;
  }
}
function compose_mapper(mapper, child_mapper) {
  return (message) => {
    return mapper(child_mapper(message));
  };
}
function new_events() {
  return new Events(empty3(), empty3());
}
function new$4() {
  return new Cache(new_events(), empty3(), empty3(), empty_list, empty_list);
}
function do_add_event(handlers, path, name2, handler) {
  return insert2(handlers, event2(path, name2), handler);
}
function add_attributes(handlers, path, attributes) {
  return fold2(attributes, handlers, (events, attribute3) => {
    if (attribute3 instanceof Event2) {
      let name2 = attribute3.name;
      let handler = attribute3.handler;
      return do_add_event(events, path, name2, handler);
    } else {
      return events;
    }
  });
}
function do_add_children(loop$handlers, loop$children, loop$vdoms, loop$parent, loop$child_index, loop$nodes) {
  while (true) {
    let handlers = loop$handlers;
    let children = loop$children;
    let vdoms = loop$vdoms;
    let parent = loop$parent;
    let child_index = loop$child_index;
    let nodes = loop$nodes;
    let next = child_index + 1;
    if (nodes instanceof Empty) {
      return new AddedChildren(handlers, children, vdoms);
    } else {
      let $ = nodes.head;
      if ($ instanceof Fragment) {
        let rest = nodes.tail;
        let key = $.key;
        let nodes$1 = $.children;
        let path = add2(parent, child_index, key);
        let $1 = do_add_children(handlers, children, vdoms, path, 0, nodes$1);
        let handlers$1 = $1.handlers;
        let children$1 = $1.children;
        let vdoms$1 = $1.vdoms;
        loop$handlers = handlers$1;
        loop$children = children$1;
        loop$vdoms = vdoms$1;
        loop$parent = parent;
        loop$child_index = next;
        loop$nodes = rest;
      } else if ($ instanceof Element2) {
        let rest = nodes.tail;
        let key = $.key;
        let attributes = $.attributes;
        let nodes$1 = $.children;
        let path = add2(parent, child_index, key);
        let handlers$1 = add_attributes(handlers, path, attributes);
        let $1 = do_add_children(handlers$1, children, vdoms, path, 0, nodes$1);
        let handlers$2 = $1.handlers;
        let children$1 = $1.children;
        let vdoms$1 = $1.vdoms;
        loop$handlers = handlers$2;
        loop$children = children$1;
        loop$vdoms = vdoms$1;
        loop$parent = parent;
        loop$child_index = next;
        loop$nodes = rest;
      } else if ($ instanceof Text) {
        let rest = nodes.tail;
        loop$handlers = handlers;
        loop$children = children;
        loop$vdoms = vdoms;
        loop$parent = parent;
        loop$child_index = next;
        loop$nodes = rest;
      } else if ($ instanceof UnsafeInnerHtml) {
        let rest = nodes.tail;
        let key = $.key;
        let attributes = $.attributes;
        let path = add2(parent, child_index, key);
        let handlers$1 = add_attributes(handlers, path, attributes);
        loop$handlers = handlers$1;
        loop$children = children;
        loop$vdoms = vdoms;
        loop$parent = parent;
        loop$child_index = next;
        loop$nodes = rest;
      } else if ($ instanceof Map2) {
        let rest = nodes.tail;
        let key = $.key;
        let mapper = $.mapper;
        let child2 = $.child;
        let path = add2(parent, child_index, key);
        let added = do_add_children(empty3(), empty3(), vdoms, subtree(path), 0, singleton_list(child2));
        let vdoms$1 = added.vdoms;
        let child_events = new Events(added.handlers, added.children);
        let child$1 = new Child(mapper, child_events);
        let children$1 = insert2(children, child(path), child$1);
        loop$handlers = handlers;
        loop$children = children$1;
        loop$vdoms = vdoms$1;
        loop$parent = parent;
        loop$child_index = next;
        loop$nodes = rest;
      } else {
        let rest = nodes.tail;
        let view = $.view;
        let child_node = view();
        let vdoms$1 = insert2(vdoms, view, child_node);
        let next$1 = child_index;
        let rest$1 = prepend(child_node, rest);
        loop$handlers = handlers;
        loop$children = children;
        loop$vdoms = vdoms$1;
        loop$parent = parent;
        loop$child_index = next$1;
        loop$nodes = rest$1;
      }
    }
  }
}
function add_children(cache, events, path, child_index, nodes) {
  let vdoms = cache.vdoms;
  let handlers = events.handlers;
  let children = events.children;
  let $ = do_add_children(handlers, children, vdoms, path, child_index, nodes);
  let handlers$1 = $.handlers;
  let children$1 = $.children;
  let vdoms$1 = $.vdoms;
  return [
    new Cache(cache.events, vdoms$1, cache.old_vdoms, cache.dispatched_paths, cache.next_dispatched_paths),
    new Events(handlers$1, children$1)
  ];
}
function add_child(cache, events, parent, index5, child2) {
  let children = singleton_list(child2);
  return add_children(cache, events, parent, index5, children);
}
function from_node(root2) {
  let cache = new$4();
  let $ = add_child(cache, cache.events, root, 0, root2);
  let cache$1 = $[0];
  let events$1 = $[1];
  return new Cache(events$1, cache$1.vdoms, cache$1.old_vdoms, cache$1.dispatched_paths, cache$1.next_dispatched_paths);
}
function tick(cache) {
  return new Cache(cache.events, empty3(), cache.vdoms, cache.next_dispatched_paths, empty_list);
}
function events(cache) {
  return cache.events;
}
function update_events(cache, events2) {
  return new Cache(events2, cache.vdoms, cache.old_vdoms, cache.dispatched_paths, cache.next_dispatched_paths);
}
function memos(cache) {
  return cache.vdoms;
}
function get_old_memo(cache, old, new$5) {
  return get_or_compute(cache.old_vdoms, old, new$5);
}
function keep_memo(cache, old, new$5) {
  let node = get_or_compute(cache.old_vdoms, old, new$5);
  let vdoms = insert2(cache.vdoms, new$5, node);
  return new Cache(cache.events, vdoms, cache.old_vdoms, cache.dispatched_paths, cache.next_dispatched_paths);
}
function add_memo(cache, new$5, node) {
  let vdoms = insert2(cache.vdoms, new$5, node);
  return new Cache(cache.events, vdoms, cache.old_vdoms, cache.dispatched_paths, cache.next_dispatched_paths);
}
function get_subtree(events2, path, old_mapper) {
  let child2 = get_or_compute(events2.children, path, () => {
    return new Child(old_mapper, new_events());
  });
  return child2.events;
}
function update_subtree(parent, path, mapper, events2) {
  let new_child = new Child(mapper, events2);
  let children = insert2(parent.children, path, new_child);
  return new Events(parent.handlers, children);
}
function add_event(events2, path, name2, handler) {
  let handlers = do_add_event(events2.handlers, path, name2, handler);
  return new Events(handlers, events2.children);
}
function do_remove_event(handlers, path, name2) {
  return remove(handlers, event2(path, name2));
}
function remove_event(events2, path, name2) {
  let handlers = do_remove_event(events2.handlers, path, name2);
  return new Events(handlers, events2.children);
}
function remove_attributes(handlers, path, attributes) {
  return fold2(attributes, handlers, (events2, attribute3) => {
    if (attribute3 instanceof Event2) {
      let name2 = attribute3.name;
      return do_remove_event(events2, path, name2);
    } else {
      return events2;
    }
  });
}
function do_remove_children(loop$handlers, loop$children, loop$vdoms, loop$parent, loop$index, loop$nodes) {
  while (true) {
    let handlers = loop$handlers;
    let children = loop$children;
    let vdoms = loop$vdoms;
    let parent = loop$parent;
    let index5 = loop$index;
    let nodes = loop$nodes;
    let next = index5 + 1;
    if (nodes instanceof Empty) {
      return new Events(handlers, children);
    } else {
      let $ = nodes.head;
      if ($ instanceof Fragment) {
        let rest = nodes.tail;
        let key = $.key;
        let nodes$1 = $.children;
        let path = add2(parent, index5, key);
        let $1 = do_remove_children(handlers, children, vdoms, path, 0, nodes$1);
        let handlers$1 = $1.handlers;
        let children$1 = $1.children;
        loop$handlers = handlers$1;
        loop$children = children$1;
        loop$vdoms = vdoms;
        loop$parent = parent;
        loop$index = next;
        loop$nodes = rest;
      } else if ($ instanceof Element2) {
        let rest = nodes.tail;
        let key = $.key;
        let attributes = $.attributes;
        let nodes$1 = $.children;
        let path = add2(parent, index5, key);
        let handlers$1 = remove_attributes(handlers, path, attributes);
        let $1 = do_remove_children(handlers$1, children, vdoms, path, 0, nodes$1);
        let handlers$2 = $1.handlers;
        let children$1 = $1.children;
        loop$handlers = handlers$2;
        loop$children = children$1;
        loop$vdoms = vdoms;
        loop$parent = parent;
        loop$index = next;
        loop$nodes = rest;
      } else if ($ instanceof Text) {
        let rest = nodes.tail;
        loop$handlers = handlers;
        loop$children = children;
        loop$vdoms = vdoms;
        loop$parent = parent;
        loop$index = next;
        loop$nodes = rest;
      } else if ($ instanceof UnsafeInnerHtml) {
        let rest = nodes.tail;
        let key = $.key;
        let attributes = $.attributes;
        let path = add2(parent, index5, key);
        let handlers$1 = remove_attributes(handlers, path, attributes);
        loop$handlers = handlers$1;
        loop$children = children;
        loop$vdoms = vdoms;
        loop$parent = parent;
        loop$index = next;
        loop$nodes = rest;
      } else if ($ instanceof Map2) {
        let rest = nodes.tail;
        let key = $.key;
        let path = add2(parent, index5, key);
        let children$1 = remove(children, child(path));
        loop$handlers = handlers;
        loop$children = children$1;
        loop$vdoms = vdoms;
        loop$parent = parent;
        loop$index = next;
        loop$nodes = rest;
      } else {
        let rest = nodes.tail;
        let view = $.view;
        let $1 = has_key(vdoms, view);
        if ($1) {
          let child2 = get2(vdoms, view);
          let nodes$1 = prepend(child2, rest);
          loop$handlers = handlers;
          loop$children = children;
          loop$vdoms = vdoms;
          loop$parent = parent;
          loop$index = index5;
          loop$nodes = nodes$1;
        } else {
          loop$handlers = handlers;
          loop$children = children;
          loop$vdoms = vdoms;
          loop$parent = parent;
          loop$index = next;
          loop$nodes = rest;
        }
      }
    }
  }
}
function remove_child(cache, events2, parent, child_index, child2) {
  return do_remove_children(events2.handlers, events2.children, cache.old_vdoms, parent, child_index, singleton_list(child2));
}
function replace_child(cache, events2, parent, child_index, prev, next) {
  let events$1 = remove_child(cache, events2, parent, child_index, prev);
  return add_child(cache, events$1, parent, child_index, next);
}
function get_handler(loop$events, loop$path, loop$mapper) {
  while (true) {
    let events2 = loop$events;
    let path = loop$path;
    let mapper = loop$mapper;
    if (path instanceof Empty) {
      return error_nil;
    } else {
      let $ = path.tail;
      if ($ instanceof Empty) {
        let key = path.head;
        let $1 = has_key(events2.handlers, key);
        if ($1) {
          let handler = get2(events2.handlers, key);
          return new Ok2(map3(handler, (handler2) => {
            return new Handler(handler2.prevent_default, handler2.stop_propagation, identity3(mapper)(handler2.message));
          }));
        } else {
          return error_nil;
        }
      } else {
        let key = path.head;
        let path$1 = $;
        let $1 = has_key(events2.children, key);
        if ($1) {
          let child2 = get2(events2.children, key);
          let mapper$1 = compose_mapper(mapper, child2.mapper);
          loop$events = child2.events;
          loop$path = path$1;
          loop$mapper = mapper$1;
        } else {
          return error_nil;
        }
      }
    }
  }
}
function decode2(cache, path, name2, event3) {
  let parts = split_subtree_path(path + separator_event + name2);
  let $ = get_handler(cache.events, parts, identity3);
  if ($ instanceof Ok2) {
    let handler = $[0];
    let $1 = run(event3, handler);
    if ($1 instanceof Ok2) {
      let handler$1 = $1[0];
      return new DecodedEvent(path, handler$1);
    } else {
      return new DispatchedEvent(path);
    }
  } else {
    return new DispatchedEvent(path);
  }
}
function dispatch(cache, event3) {
  let next_dispatched_paths = prepend(event3.path, cache.next_dispatched_paths);
  let cache$1 = new Cache(cache.events, cache.vdoms, cache.old_vdoms, cache.dispatched_paths, next_dispatched_paths);
  if (event3 instanceof DecodedEvent) {
    let handler = event3.handler;
    return [cache$1, new Ok2(handler)];
  } else {
    return [cache$1, error_nil];
  }
}
function handle(cache, path, name2, event3) {
  let _pipe = decode2(cache, path, name2, event3);
  return ((_capture) => {
    return dispatch(cache, _capture);
  })(_pipe);
}
function has_dispatched_events(cache, path) {
  return matches(path, cache.dispatched_paths);
}

// build/dev/javascript/lustre/lustre/runtime/server/runtime.mjs
class ClientDispatchedMessage extends CustomType {
  constructor(message) {
    super();
    this.message = message;
  }
}
var Message$isClientDispatchedMessage = (value2) => value2 instanceof ClientDispatchedMessage;
class ClientRegisteredCallback extends CustomType {
  constructor(callback) {
    super();
    this.callback = callback;
  }
}
var Message$isClientRegisteredCallback = (value2) => value2 instanceof ClientRegisteredCallback;
class ClientDeregisteredCallback extends CustomType {
  constructor(callback) {
    super();
    this.callback = callback;
  }
}
var Message$isClientDeregisteredCallback = (value2) => value2 instanceof ClientDeregisteredCallback;
class EffectDispatchedMessage extends CustomType {
  constructor(message) {
    super();
    this.message = message;
  }
}
var Message$EffectDispatchedMessage = (message) => new EffectDispatchedMessage(message);
var Message$isEffectDispatchedMessage = (value2) => value2 instanceof EffectDispatchedMessage;
class EffectEmitEvent extends CustomType {
  constructor(name2, data2) {
    super();
    this.name = name2;
    this.data = data2;
  }
}
var Message$EffectEmitEvent = (name2, data2) => new EffectEmitEvent(name2, data2);
var Message$isEffectEmitEvent = (value2) => value2 instanceof EffectEmitEvent;
class EffectProvidedValue extends CustomType {
  constructor(key, value2) {
    super();
    this.key = key;
    this.value = value2;
  }
}
var Message$EffectProvidedValue = (key, value2) => new EffectProvidedValue(key, value2);
var Message$isEffectProvidedValue = (value2) => value2 instanceof EffectProvidedValue;
class EffectRequestedContextSubscription extends CustomType {
  constructor(key, decoder) {
    super();
    this.key = key;
    this.decoder = decoder;
  }
}
var Message$EffectRequestedContextSubscription = (key, decoder) => new EffectRequestedContextSubscription(key, decoder);
var Message$isEffectRequestedContextSubscription = (value2) => value2 instanceof EffectRequestedContextSubscription;
class EffectRemovedContextSubscription extends CustomType {
  constructor(key) {
    super();
    this.key = key;
  }
}
var Message$EffectRemovedContextSubscription = (key) => new EffectRemovedContextSubscription(key);
var Message$isEffectRemovedContextSubscription = (value2) => value2 instanceof EffectRemovedContextSubscription;
class SystemRequestedShutdown extends CustomType {
}
var Message$SystemRequestedShutdown$const = new SystemRequestedShutdown;
var Message$isSystemRequestedShutdown = (value2) => value2 instanceof SystemRequestedShutdown;

// build/dev/javascript/lustre/lustre/runtime/app.mjs
class App extends CustomType {
  constructor(name2, init, update2, view, config) {
    super();
    this.name = name2;
    this.init = init;
    this.update = update2;
    this.view = view;
    this.config = config;
  }
}
class Config2 extends CustomType {
  constructor(open_shadow_root, adopt_styles, delegates_focus, attributes, properties, contexts, is_form_associated, on_form_autofill, on_form_reset, on_form_restore, on_form_disabled, on_connect, on_adopt, on_disconnect) {
    super();
    this.open_shadow_root = open_shadow_root;
    this.adopt_styles = adopt_styles;
    this.delegates_focus = delegates_focus;
    this.attributes = attributes;
    this.properties = properties;
    this.contexts = contexts;
    this.is_form_associated = is_form_associated;
    this.on_form_autofill = on_form_autofill;
    this.on_form_reset = on_form_reset;
    this.on_form_restore = on_form_restore;
    this.on_form_disabled = on_form_disabled;
    this.on_connect = on_connect;
    this.on_adopt = on_adopt;
    this.on_disconnect = on_disconnect;
  }
}
var default_config = /* @__PURE__ */ new Config2(true, true, false, empty_list, empty_list, empty_list, false, Option$None$const, Option$None$const, Option$None$const, Option$None$const, Option$None$const, Option$None$const, Option$None$const);

// build/dev/javascript/lustre/lustre/internals/equals.ffi.mjs
var isEqual2 = (a2, b) => {
  if (a2 === b) {
    return true;
  }
  if (a2 == null || b == null) {
    return false;
  }
  const type = typeof a2;
  if (type !== typeof b) {
    return false;
  }
  if (type !== "object") {
    return false;
  }
  const ctor = a2.constructor;
  if (ctor !== b.constructor) {
    return false;
  }
  if (Array.isArray(a2)) {
    return areArraysEqual(a2, b);
  }
  return areObjectsEqual(a2, b);
};
var areArraysEqual = (a2, b) => {
  let index5 = a2.length;
  if (index5 !== b.length) {
    return false;
  }
  while (index5--) {
    if (!isEqual2(a2[index5], b[index5])) {
      return false;
    }
  }
  return true;
};
var areObjectsEqual = (a2, b) => {
  const properties = Object.keys(a2);
  let index5 = properties.length;
  if (Object.keys(b).length !== index5) {
    return false;
  }
  while (index5--) {
    const property3 = properties[index5];
    if (!Object.hasOwn(b, property3)) {
      return false;
    }
    if (!isEqual2(a2[property3], b[property3])) {
      return false;
    }
  }
  return true;
};

// build/dev/javascript/lustre/lustre/vdom/diff.mjs
class Diff extends CustomType {
  constructor(patch, cache) {
    super();
    this.patch = patch;
    this.cache = cache;
  }
}
class PartialDiff extends CustomType {
  constructor(patch, cache, events2) {
    super();
    this.patch = patch;
    this.cache = cache;
    this.events = events2;
  }
}

class AttributeChange extends CustomType {
  constructor(added, removed, events2) {
    super();
    this.added = added;
    this.removed = removed;
    this.events = events2;
  }
}
function diff_attributes(loop$controlled, loop$path, loop$events, loop$old, loop$new, loop$added, loop$removed) {
  while (true) {
    let controlled = loop$controlled;
    let path = loop$path;
    let events2 = loop$events;
    let old = loop$old;
    let new$5 = loop$new;
    let added = loop$added;
    let removed = loop$removed;
    if (old instanceof Empty) {
      if (new$5 instanceof Empty) {
        return new AttributeChange(added, removed, events2);
      } else {
        let $ = new$5.head;
        if ($ instanceof Event2) {
          let next = $;
          let new$1 = new$5.tail;
          let name2 = $.name;
          let handler = $.handler;
          let events$1 = add_event(events2, path, name2, handler);
          let added$1 = prepend(next, added);
          loop$controlled = controlled;
          loop$path = path;
          loop$events = events$1;
          loop$old = old;
          loop$new = new$1;
          loop$added = added$1;
          loop$removed = removed;
        } else {
          let next = $;
          let new$1 = new$5.tail;
          let added$1 = prepend(next, added);
          loop$controlled = controlled;
          loop$path = path;
          loop$events = events2;
          loop$old = old;
          loop$new = new$1;
          loop$added = added$1;
          loop$removed = removed;
        }
      }
    } else if (new$5 instanceof Empty) {
      let $ = old.head;
      if ($ instanceof Event2) {
        let prev = $;
        let old$1 = old.tail;
        let name2 = $.name;
        let events$1 = remove_event(events2, path, name2);
        let removed$1 = prepend(prev, removed);
        loop$controlled = controlled;
        loop$path = path;
        loop$events = events$1;
        loop$old = old$1;
        loop$new = new$5;
        loop$added = added;
        loop$removed = removed$1;
      } else {
        let prev = $;
        let old$1 = old.tail;
        let removed$1 = prepend(prev, removed);
        loop$controlled = controlled;
        loop$path = path;
        loop$events = events2;
        loop$old = old$1;
        loop$new = new$5;
        loop$added = added;
        loop$removed = removed$1;
      }
    } else {
      let prev = old.head;
      let remaining_old = old.tail;
      let next = new$5.head;
      let remaining_new = new$5.tail;
      let $ = compare3(prev, next);
      if ($ instanceof Lt) {
        if (prev instanceof Event2) {
          let name2 = prev.name;
          loop$controlled = controlled;
          loop$path = path;
          loop$events = remove_event(events2, path, name2);
          loop$old = remaining_old;
          loop$new = new$5;
          loop$added = added;
          loop$removed = prepend(prev, removed);
        } else {
          loop$controlled = controlled;
          loop$path = path;
          loop$events = events2;
          loop$old = remaining_old;
          loop$new = new$5;
          loop$added = added;
          loop$removed = prepend(prev, removed);
        }
      } else if ($ instanceof Eq) {
        if (prev instanceof Attribute) {
          if (next instanceof Attribute) {
            let _block;
            let $1 = next.name;
            if ($1 === "value") {
              _block = controlled || prev.value !== next.value;
            } else if ($1 === "checked") {
              _block = controlled || prev.value !== next.value;
            } else if ($1 === "selected") {
              _block = controlled || prev.value !== next.value;
            } else {
              _block = prev.value !== next.value;
            }
            let has_changes = _block;
            let _block$1;
            if (has_changes) {
              _block$1 = prepend(next, added);
            } else {
              _block$1 = added;
            }
            let added$1 = _block$1;
            loop$controlled = controlled;
            loop$path = path;
            loop$events = events2;
            loop$old = remaining_old;
            loop$new = remaining_new;
            loop$added = added$1;
            loop$removed = removed;
          } else if (next instanceof Event2) {
            let name2 = next.name;
            let handler = next.handler;
            loop$controlled = controlled;
            loop$path = path;
            loop$events = add_event(events2, path, name2, handler);
            loop$old = remaining_old;
            loop$new = remaining_new;
            loop$added = prepend(next, added);
            loop$removed = prepend(prev, removed);
          } else {
            loop$controlled = controlled;
            loop$path = path;
            loop$events = events2;
            loop$old = remaining_old;
            loop$new = remaining_new;
            loop$added = prepend(next, added);
            loop$removed = prepend(prev, removed);
          }
        } else if (prev instanceof Property) {
          if (next instanceof Property) {
            let _block;
            let $1 = next.name;
            if ($1 === "scrollLeft") {
              _block = true;
            } else if ($1 === "scrollRight") {
              _block = true;
            } else if ($1 === "value") {
              _block = controlled || !isEqual2(prev.value, next.value);
            } else if ($1 === "checked") {
              _block = controlled || !isEqual2(prev.value, next.value);
            } else if ($1 === "selected") {
              _block = controlled || !isEqual2(prev.value, next.value);
            } else {
              _block = !isEqual2(prev.value, next.value);
            }
            let has_changes = _block;
            let _block$1;
            if (has_changes) {
              _block$1 = prepend(next, added);
            } else {
              _block$1 = added;
            }
            let added$1 = _block$1;
            loop$controlled = controlled;
            loop$path = path;
            loop$events = events2;
            loop$old = remaining_old;
            loop$new = remaining_new;
            loop$added = added$1;
            loop$removed = removed;
          } else if (next instanceof Event2) {
            let name2 = next.name;
            let handler = next.handler;
            loop$controlled = controlled;
            loop$path = path;
            loop$events = add_event(events2, path, name2, handler);
            loop$old = remaining_old;
            loop$new = remaining_new;
            loop$added = prepend(next, added);
            loop$removed = prepend(prev, removed);
          } else {
            loop$controlled = controlled;
            loop$path = path;
            loop$events = events2;
            loop$old = remaining_old;
            loop$new = remaining_new;
            loop$added = prepend(next, added);
            loop$removed = prepend(prev, removed);
          }
        } else if (next instanceof Event2) {
          let name2 = next.name;
          let handler = next.handler;
          let has_changes = prev.prevent_default.kind !== next.prevent_default.kind || prev.stop_propagation.kind !== next.stop_propagation.kind || prev.debounce !== next.debounce || prev.throttle !== next.throttle;
          let _block;
          if (has_changes) {
            _block = prepend(next, added);
          } else {
            _block = added;
          }
          let added$1 = _block;
          loop$controlled = controlled;
          loop$path = path;
          loop$events = add_event(events2, path, name2, handler);
          loop$old = remaining_old;
          loop$new = remaining_new;
          loop$added = added$1;
          loop$removed = removed;
        } else {
          let name2 = prev.name;
          loop$controlled = controlled;
          loop$path = path;
          loop$events = remove_event(events2, path, name2);
          loop$old = remaining_old;
          loop$new = remaining_new;
          loop$added = prepend(next, added);
          loop$removed = prepend(prev, removed);
        }
      } else if (next instanceof Event2) {
        let name2 = next.name;
        let handler = next.handler;
        loop$controlled = controlled;
        loop$path = path;
        loop$events = add_event(events2, path, name2, handler);
        loop$old = old;
        loop$new = remaining_new;
        loop$added = prepend(next, added);
        loop$removed = removed;
      } else {
        loop$controlled = controlled;
        loop$path = path;
        loop$events = events2;
        loop$old = old;
        loop$new = remaining_new;
        loop$added = prepend(next, added);
        loop$removed = removed;
      }
    }
  }
}
function is_controlled(cache, namespace, tag, path) {
  if (tag === "input" && namespace === "") {
    return has_dispatched_events(cache, path);
  } else if (tag === "select" && namespace === "") {
    return has_dispatched_events(cache, path);
  } else if (tag === "textarea" && namespace === "") {
    return has_dispatched_events(cache, path);
  } else {
    return false;
  }
}
function do_diff(loop$old, loop$old_keyed, loop$new, loop$new_keyed, loop$moved, loop$moved_offset, loop$removed, loop$node_index, loop$patch_index, loop$changes, loop$children, loop$path, loop$cache, loop$events) {
  while (true) {
    let old = loop$old;
    let old_keyed = loop$old_keyed;
    let new$5 = loop$new;
    let new_keyed = loop$new_keyed;
    let moved = loop$moved;
    let moved_offset = loop$moved_offset;
    let removed = loop$removed;
    let node_index = loop$node_index;
    let patch_index = loop$patch_index;
    let changes = loop$changes;
    let children = loop$children;
    let path = loop$path;
    let cache = loop$cache;
    let events2 = loop$events;
    if (old instanceof Empty) {
      if (new$5 instanceof Empty) {
        let _block;
        let $ = is_browser();
        if (changes instanceof Empty) {
          if (children instanceof Empty) {
            _block = new$3(patch_index, removed, changes, children);
          } else if (!$ && children.tail instanceof Empty && removed === 0) {
            let child2 = children.head;
            _block = add_parent(child2, patch_index);
          } else {
            _block = new$3(patch_index, removed, changes, children);
          }
        } else {
          _block = new$3(patch_index, removed, changes, children);
        }
        let patch = _block;
        return new PartialDiff(patch, cache, events2);
      } else {
        let $ = add_children(cache, events2, path, node_index, new$5);
        let cache$1 = $[0];
        let events$1 = $[1];
        let insert4 = insert3(new$5, node_index - moved_offset);
        let changes$1 = prepend(insert4, changes);
        let patch = new$3(patch_index, removed, changes$1, children);
        return new PartialDiff(patch, cache$1, events$1);
      }
    } else if (new$5 instanceof Empty) {
      let prev = old.head;
      let old$1 = old.tail;
      let $ = prev.key === "" || !has_key(moved, prev.key);
      if ($) {
        let events$1 = remove_child(cache, events2, path, node_index, prev);
        loop$old = old$1;
        loop$old_keyed = old_keyed;
        loop$new = new$5;
        loop$new_keyed = new_keyed;
        loop$moved = moved;
        loop$moved_offset = moved_offset;
        loop$removed = removed + 1;
        loop$node_index = node_index;
        loop$patch_index = patch_index;
        loop$changes = changes;
        loop$children = children;
        loop$path = path;
        loop$cache = cache;
        loop$events = events$1;
      } else {
        loop$old = old$1;
        loop$old_keyed = old_keyed;
        loop$new = new$5;
        loop$new_keyed = new_keyed;
        loop$moved = moved;
        loop$moved_offset = moved_offset;
        loop$removed = removed;
        loop$node_index = node_index;
        loop$patch_index = patch_index;
        loop$changes = changes;
        loop$children = children;
        loop$path = path;
        loop$cache = cache;
        loop$events = events2;
      }
    } else {
      let prev = old.head;
      let next = new$5.head;
      if (prev.key !== next.key) {
        let old_remaining = old.tail;
        let new_remaining = new$5.tail;
        let next_did_exist = has_key(old_keyed, next.key);
        let prev_does_exist = has_key(new_keyed, prev.key);
        if (prev_does_exist) {
          if (next_did_exist) {
            let $ = has_key(moved, prev.key);
            if ($) {
              loop$old = old_remaining;
              loop$old_keyed = old_keyed;
              loop$new = new$5;
              loop$new_keyed = new_keyed;
              loop$moved = moved;
              loop$moved_offset = moved_offset - 1;
              loop$removed = removed;
              loop$node_index = node_index;
              loop$patch_index = patch_index;
              loop$changes = changes;
              loop$children = children;
              loop$path = path;
              loop$cache = cache;
              loop$events = events2;
            } else {
              let match = get2(old_keyed, next.key);
              let before = node_index - moved_offset;
              let changes$1 = prepend(move(next.key, before), changes);
              let moved$1 = insert2(moved, next.key, undefined);
              loop$old = prepend(match, old);
              loop$old_keyed = old_keyed;
              loop$new = new$5;
              loop$new_keyed = new_keyed;
              loop$moved = moved$1;
              loop$moved_offset = moved_offset + 1;
              loop$removed = removed;
              loop$node_index = node_index;
              loop$patch_index = patch_index;
              loop$changes = changes$1;
              loop$children = children;
              loop$path = path;
              loop$cache = cache;
              loop$events = events2;
            }
          } else {
            let before = node_index - moved_offset;
            let $ = add_child(cache, events2, path, node_index, next);
            let cache$1 = $[0];
            let events$1 = $[1];
            let insert4 = insert3(singleton_list(next), before);
            let changes$1 = prepend(insert4, changes);
            loop$old = old;
            loop$old_keyed = old_keyed;
            loop$new = new_remaining;
            loop$new_keyed = new_keyed;
            loop$moved = moved;
            loop$moved_offset = moved_offset + 1;
            loop$removed = removed;
            loop$node_index = node_index + 1;
            loop$patch_index = patch_index;
            loop$changes = changes$1;
            loop$children = children;
            loop$path = path;
            loop$cache = cache$1;
            loop$events = events$1;
          }
        } else if (next_did_exist) {
          let index5 = node_index - moved_offset;
          let changes$1 = prepend(remove2(index5), changes);
          let events$1 = remove_child(cache, events2, path, node_index, prev);
          loop$old = old_remaining;
          loop$old_keyed = old_keyed;
          loop$new = new$5;
          loop$new_keyed = new_keyed;
          loop$moved = moved;
          loop$moved_offset = moved_offset - 1;
          loop$removed = removed;
          loop$node_index = node_index;
          loop$patch_index = patch_index;
          loop$changes = changes$1;
          loop$children = children;
          loop$path = path;
          loop$cache = cache;
          loop$events = events$1;
        } else {
          let change = replace2(node_index - moved_offset, next);
          let $ = replace_child(cache, events2, path, node_index, prev, next);
          let cache$1 = $[0];
          let events$1 = $[1];
          loop$old = old_remaining;
          loop$old_keyed = old_keyed;
          loop$new = new_remaining;
          loop$new_keyed = new_keyed;
          loop$moved = moved;
          loop$moved_offset = moved_offset;
          loop$removed = removed;
          loop$node_index = node_index + 1;
          loop$patch_index = patch_index;
          loop$changes = prepend(change, changes);
          loop$children = children;
          loop$path = path;
          loop$cache = cache$1;
          loop$events = events$1;
        }
      } else {
        let $ = old.head;
        if ($ instanceof Fragment) {
          let $1 = new$5.head;
          if ($1 instanceof Fragment) {
            let prev$1 = $;
            let old$1 = old.tail;
            let next$1 = $1;
            let new$1 = new$5.tail;
            let $2 = do_diff(prev$1.children, prev$1.keyed_children, next$1.children, next$1.keyed_children, empty3(), 0, 0, 0, node_index, empty_list, empty_list, add2(path, node_index, next$1.key), cache, events2);
            let patch = $2.patch;
            let cache$1 = $2.cache;
            let events$1 = $2.events;
            let _block;
            if (patch.changes instanceof Empty && patch.children instanceof Empty && patch.removed === 0) {
              _block = children;
            } else {
              _block = prepend(patch, children);
            }
            let children$1 = _block;
            loop$old = old$1;
            loop$old_keyed = old_keyed;
            loop$new = new$1;
            loop$new_keyed = new_keyed;
            loop$moved = moved;
            loop$moved_offset = moved_offset;
            loop$removed = removed;
            loop$node_index = node_index + 1;
            loop$patch_index = patch_index;
            loop$changes = changes;
            loop$children = children$1;
            loop$path = path;
            loop$cache = cache$1;
            loop$events = events$1;
          } else {
            let prev$1 = $;
            let old_remaining$1 = old.tail;
            let next$1 = $1;
            let new_remaining$1 = new$5.tail;
            let change = replace2(node_index - moved_offset, next$1);
            let $2 = replace_child(cache, events2, path, node_index, prev$1, next$1);
            let cache$1 = $2[0];
            let events$1 = $2[1];
            loop$old = old_remaining$1;
            loop$old_keyed = old_keyed;
            loop$new = new_remaining$1;
            loop$new_keyed = new_keyed;
            loop$moved = moved;
            loop$moved_offset = moved_offset;
            loop$removed = removed;
            loop$node_index = node_index + 1;
            loop$patch_index = patch_index;
            loop$changes = prepend(change, changes);
            loop$children = children;
            loop$path = path;
            loop$cache = cache$1;
            loop$events = events$1;
          }
        } else if ($ instanceof Element2) {
          let $1 = new$5.head;
          if ($1 instanceof Element2) {
            let prev$1 = $;
            let next$1 = $1;
            if (prev$1.namespace === next$1.namespace && prev$1.tag === next$1.tag) {
              let old$1 = old.tail;
              let new$1 = new$5.tail;
              let child_path = add2(path, node_index, next$1.key);
              let controlled = is_controlled(cache, next$1.namespace, next$1.tag, child_path);
              let $2 = diff_attributes(controlled, child_path, events2, prev$1.attributes, next$1.attributes, empty_list, empty_list);
              let added_attrs = $2.added;
              let removed_attrs = $2.removed;
              let events$1 = $2.events;
              let _block;
              if (added_attrs instanceof Empty && removed_attrs instanceof Empty) {
                _block = empty_list;
              } else {
                _block = singleton_list(update(added_attrs, removed_attrs));
              }
              let initial_child_changes = _block;
              let $3 = do_diff(prev$1.children, prev$1.keyed_children, next$1.children, next$1.keyed_children, empty3(), 0, 0, 0, node_index, initial_child_changes, empty_list, child_path, cache, events$1);
              let patch = $3.patch;
              let cache$1 = $3.cache;
              let events$2 = $3.events;
              let _block$1;
              if (patch.changes instanceof Empty && patch.children instanceof Empty && patch.removed === 0) {
                _block$1 = children;
              } else {
                _block$1 = prepend(patch, children);
              }
              let children$1 = _block$1;
              loop$old = old$1;
              loop$old_keyed = old_keyed;
              loop$new = new$1;
              loop$new_keyed = new_keyed;
              loop$moved = moved;
              loop$moved_offset = moved_offset;
              loop$removed = removed;
              loop$node_index = node_index + 1;
              loop$patch_index = patch_index;
              loop$changes = changes;
              loop$children = children$1;
              loop$path = path;
              loop$cache = cache$1;
              loop$events = events$2;
            } else {
              let prev$2 = $;
              let old_remaining$1 = old.tail;
              let next$2 = $1;
              let new_remaining$1 = new$5.tail;
              let change = replace2(node_index - moved_offset, next$2);
              let $4 = replace_child(cache, events2, path, node_index, prev$2, next$2);
              let cache$2 = $4[0];
              let events$3 = $4[1];
              loop$old = old_remaining$1;
              loop$old_keyed = old_keyed;
              loop$new = new_remaining$1;
              loop$new_keyed = new_keyed;
              loop$moved = moved;
              loop$moved_offset = moved_offset;
              loop$removed = removed;
              loop$node_index = node_index + 1;
              loop$patch_index = patch_index;
              loop$changes = prepend(change, changes);
              loop$children = children;
              loop$path = path;
              loop$cache = cache$2;
              loop$events = events$3;
            }
          } else {
            let prev$1 = $;
            let old_remaining$1 = old.tail;
            let next$1 = $1;
            let new_remaining$1 = new$5.tail;
            let change = replace2(node_index - moved_offset, next$1);
            let $2 = replace_child(cache, events2, path, node_index, prev$1, next$1);
            let cache$1 = $2[0];
            let events$1 = $2[1];
            loop$old = old_remaining$1;
            loop$old_keyed = old_keyed;
            loop$new = new_remaining$1;
            loop$new_keyed = new_keyed;
            loop$moved = moved;
            loop$moved_offset = moved_offset;
            loop$removed = removed;
            loop$node_index = node_index + 1;
            loop$patch_index = patch_index;
            loop$changes = prepend(change, changes);
            loop$children = children;
            loop$path = path;
            loop$cache = cache$1;
            loop$events = events$1;
          }
        } else if ($ instanceof Text) {
          let $1 = new$5.head;
          if ($1 instanceof Text) {
            let prev$1 = $;
            let next$1 = $1;
            if (prev$1.content === next$1.content) {
              let old$1 = old.tail;
              let new$1 = new$5.tail;
              loop$old = old$1;
              loop$old_keyed = old_keyed;
              loop$new = new$1;
              loop$new_keyed = new_keyed;
              loop$moved = moved;
              loop$moved_offset = moved_offset;
              loop$removed = removed;
              loop$node_index = node_index + 1;
              loop$patch_index = patch_index;
              loop$changes = changes;
              loop$children = children;
              loop$path = path;
              loop$cache = cache;
              loop$events = events2;
            } else {
              let old$2 = old.tail;
              let next$2 = $1;
              let new$22 = new$5.tail;
              let child2 = new$3(node_index, 0, singleton_list(replace_text(next$2.content)), empty_list);
              loop$old = old$2;
              loop$old_keyed = old_keyed;
              loop$new = new$22;
              loop$new_keyed = new_keyed;
              loop$moved = moved;
              loop$moved_offset = moved_offset;
              loop$removed = removed;
              loop$node_index = node_index + 1;
              loop$patch_index = patch_index;
              loop$changes = changes;
              loop$children = prepend(child2, children);
              loop$path = path;
              loop$cache = cache;
              loop$events = events2;
            }
          } else {
            let prev$1 = $;
            let old_remaining$1 = old.tail;
            let next$1 = $1;
            let new_remaining$1 = new$5.tail;
            let change = replace2(node_index - moved_offset, next$1);
            let $2 = replace_child(cache, events2, path, node_index, prev$1, next$1);
            let cache$1 = $2[0];
            let events$1 = $2[1];
            loop$old = old_remaining$1;
            loop$old_keyed = old_keyed;
            loop$new = new_remaining$1;
            loop$new_keyed = new_keyed;
            loop$moved = moved;
            loop$moved_offset = moved_offset;
            loop$removed = removed;
            loop$node_index = node_index + 1;
            loop$patch_index = patch_index;
            loop$changes = prepend(change, changes);
            loop$children = children;
            loop$path = path;
            loop$cache = cache$1;
            loop$events = events$1;
          }
        } else if ($ instanceof UnsafeInnerHtml) {
          let $1 = new$5.head;
          if ($1 instanceof UnsafeInnerHtml) {
            let prev$1 = $;
            let old$1 = old.tail;
            let next$1 = $1;
            let new$1 = new$5.tail;
            let child_path = add2(path, node_index, next$1.key);
            let $2 = diff_attributes(false, child_path, events2, prev$1.attributes, next$1.attributes, empty_list, empty_list);
            let added_attrs = $2.added;
            let removed_attrs = $2.removed;
            let events$1 = $2.events;
            let _block;
            if (added_attrs instanceof Empty && removed_attrs instanceof Empty) {
              _block = empty_list;
            } else {
              _block = singleton_list(update(added_attrs, removed_attrs));
            }
            let child_changes = _block;
            let _block$1;
            let $3 = prev$1.inner_html === next$1.inner_html;
            if ($3) {
              _block$1 = child_changes;
            } else {
              _block$1 = prepend(replace_inner_html(next$1.inner_html), child_changes);
            }
            let child_changes$1 = _block$1;
            let _block$2;
            if (child_changes$1 instanceof Empty) {
              _block$2 = children;
            } else {
              _block$2 = prepend(new$3(node_index, 0, child_changes$1, empty_list), children);
            }
            let children$1 = _block$2;
            loop$old = old$1;
            loop$old_keyed = old_keyed;
            loop$new = new$1;
            loop$new_keyed = new_keyed;
            loop$moved = moved;
            loop$moved_offset = moved_offset;
            loop$removed = removed;
            loop$node_index = node_index + 1;
            loop$patch_index = patch_index;
            loop$changes = changes;
            loop$children = children$1;
            loop$path = path;
            loop$cache = cache;
            loop$events = events$1;
          } else {
            let prev$1 = $;
            let old_remaining$1 = old.tail;
            let next$1 = $1;
            let new_remaining$1 = new$5.tail;
            let change = replace2(node_index - moved_offset, next$1);
            let $2 = replace_child(cache, events2, path, node_index, prev$1, next$1);
            let cache$1 = $2[0];
            let events$1 = $2[1];
            loop$old = old_remaining$1;
            loop$old_keyed = old_keyed;
            loop$new = new_remaining$1;
            loop$new_keyed = new_keyed;
            loop$moved = moved;
            loop$moved_offset = moved_offset;
            loop$removed = removed;
            loop$node_index = node_index + 1;
            loop$patch_index = patch_index;
            loop$changes = prepend(change, changes);
            loop$children = children;
            loop$path = path;
            loop$cache = cache$1;
            loop$events = events$1;
          }
        } else if ($ instanceof Map2) {
          let $1 = new$5.head;
          if ($1 instanceof Map2) {
            let prev$1 = $;
            let old$1 = old.tail;
            let next$1 = $1;
            let new$1 = new$5.tail;
            let child_path = add2(path, node_index, next$1.key);
            let child_key = child(child_path);
            let $2 = do_diff(singleton_list(prev$1.child), empty3(), singleton_list(next$1.child), empty3(), empty3(), 0, 0, 0, node_index, empty_list, empty_list, subtree(child_path), cache, get_subtree(events2, child_key, prev$1.mapper));
            let patch = $2.patch;
            let cache$1 = $2.cache;
            let child_events = $2.events;
            let events$1 = update_subtree(events2, child_key, next$1.mapper, child_events);
            let _block;
            if (patch.changes instanceof Empty && patch.children instanceof Empty && patch.removed === 0) {
              _block = children;
            } else {
              _block = prepend(patch, children);
            }
            let children$1 = _block;
            loop$old = old$1;
            loop$old_keyed = old_keyed;
            loop$new = new$1;
            loop$new_keyed = new_keyed;
            loop$moved = moved;
            loop$moved_offset = moved_offset;
            loop$removed = removed;
            loop$node_index = node_index + 1;
            loop$patch_index = patch_index;
            loop$changes = changes;
            loop$children = children$1;
            loop$path = path;
            loop$cache = cache$1;
            loop$events = events$1;
          } else {
            let prev$1 = $;
            let old_remaining$1 = old.tail;
            let next$1 = $1;
            let new_remaining$1 = new$5.tail;
            let change = replace2(node_index - moved_offset, next$1);
            let $2 = replace_child(cache, events2, path, node_index, prev$1, next$1);
            let cache$1 = $2[0];
            let events$1 = $2[1];
            loop$old = old_remaining$1;
            loop$old_keyed = old_keyed;
            loop$new = new_remaining$1;
            loop$new_keyed = new_keyed;
            loop$moved = moved;
            loop$moved_offset = moved_offset;
            loop$removed = removed;
            loop$node_index = node_index + 1;
            loop$patch_index = patch_index;
            loop$changes = prepend(change, changes);
            loop$children = children;
            loop$path = path;
            loop$cache = cache$1;
            loop$events = events$1;
          }
        } else {
          let $1 = new$5.head;
          if ($1 instanceof Memo) {
            let prev$1 = $;
            let old$1 = old.tail;
            let next$1 = $1;
            let new$1 = new$5.tail;
            let $2 = equal_lists(prev$1.dependencies, next$1.dependencies);
            if ($2) {
              let cache$1 = keep_memo(cache, prev$1.view, next$1.view);
              loop$old = old$1;
              loop$old_keyed = old_keyed;
              loop$new = new$1;
              loop$new_keyed = new_keyed;
              loop$moved = moved;
              loop$moved_offset = moved_offset;
              loop$removed = removed;
              loop$node_index = node_index + 1;
              loop$patch_index = patch_index;
              loop$changes = changes;
              loop$children = children;
              loop$path = path;
              loop$cache = cache$1;
              loop$events = events2;
            } else {
              let prev_node = get_old_memo(cache, prev$1.view, prev$1.view);
              let next_node = next$1.view();
              let cache$1 = add_memo(cache, next$1.view, next_node);
              loop$old = prepend(prev_node, old$1);
              loop$old_keyed = old_keyed;
              loop$new = prepend(next_node, new$1);
              loop$new_keyed = new_keyed;
              loop$moved = moved;
              loop$moved_offset = moved_offset;
              loop$removed = removed;
              loop$node_index = node_index;
              loop$patch_index = patch_index;
              loop$changes = changes;
              loop$children = children;
              loop$path = path;
              loop$cache = cache$1;
              loop$events = events2;
            }
          } else {
            let prev$1 = $;
            let old_remaining$1 = old.tail;
            let next$1 = $1;
            let new_remaining$1 = new$5.tail;
            let change = replace2(node_index - moved_offset, next$1);
            let $2 = replace_child(cache, events2, path, node_index, prev$1, next$1);
            let cache$1 = $2[0];
            let events$1 = $2[1];
            loop$old = old_remaining$1;
            loop$old_keyed = old_keyed;
            loop$new = new_remaining$1;
            loop$new_keyed = new_keyed;
            loop$moved = moved;
            loop$moved_offset = moved_offset;
            loop$removed = removed;
            loop$node_index = node_index + 1;
            loop$patch_index = patch_index;
            loop$changes = prepend(change, changes);
            loop$children = children;
            loop$path = path;
            loop$cache = cache$1;
            loop$events = events$1;
          }
        }
      }
    }
  }
}
function diff(cache, old, new$5) {
  let cache$1 = tick(cache);
  let $ = do_diff(singleton_list(old), empty3(), singleton_list(new$5), empty3(), empty3(), 0, 0, 0, 0, empty_list, empty_list, root, cache$1, events(cache$1));
  let patch = $.patch;
  let cache$2 = $.cache;
  let events2 = $.events;
  return new Diff(patch, update_events(cache$2, events2));
}

// build/dev/javascript/lustre/lustre/internals/list.ffi.mjs
var toList2 = (arr) => arr.reduceRight((xs, x) => List$NonEmpty(x, xs), empty_list);
var iterate = (list4, callback) => {
  if (Array.isArray(list4)) {
    for (let i = 0;i < list4.length; i++) {
      callback(list4[i]);
    }
  } else if (list4) {
    for (list4;List$NonEmpty$rest(list4); list4 = List$NonEmpty$rest(list4)) {
      callback(List$NonEmpty$first(list4));
    }
  }
};
var append4 = (a2, b) => {
  if (!List$NonEmpty$rest(a2)) {
    return b;
  } else if (!List$NonEmpty$rest(b)) {
    return a2;
  } else {
    return append2(a2, b);
  }
};

// build/dev/javascript/lustre/lustre/internals/constants.ffi.mjs
var NAMESPACE_HTML = "http://www.w3.org/1999/xhtml";
var ELEMENT_NODE = 1;
var TEXT_NODE = 3;
var COMMENT_NODE = 8;
var SUPPORTS_MOVE_BEFORE = !!globalThis.HTMLElement?.prototype?.moveBefore;

// build/dev/javascript/lustre/lustre/vdom/reconciler.ffi.mjs
var setTimeout2 = globalThis.setTimeout;
var clearTimeout = globalThis.clearTimeout;
var createElementNS = (ns, name2) => globalThis.document.createElementNS(ns, name2);
var createTextNode = (data2) => globalThis.document.createTextNode(data2);
var createComment = (data2) => globalThis.document.createComment(data2);
var createDocumentFragment = () => globalThis.document.createDocumentFragment();
var insertBefore = (parent, node, reference) => parent.insertBefore(node, reference);
var moveBefore = SUPPORTS_MOVE_BEFORE ? (parent, node, reference) => parent.moveBefore(node, reference) : insertBefore;
var removeChild = (parent, child2) => parent.removeChild(child2);
var getAttribute = (node, name2) => node.getAttribute(name2);
var setAttribute = (node, name2, value2) => node.setAttribute(name2, value2);
var removeAttribute = (node, name2) => node.removeAttribute(name2);
var addEventListener = (node, name2, handler, options) => node.addEventListener(name2, handler, options);
var removeEventListener = (node, name2, handler) => node.removeEventListener(name2, handler);
var setInnerHtml = (node, innerHtml) => node.innerHTML = innerHtml;
var setData = (node, data2) => node.data = data2;
var meta = Symbol("lustre");

class MetadataNode {
  constructor(kind, parent, node, key) {
    this.kind = kind;
    this.key = key;
    this.parent = parent;
    this.children = [];
    this.node = node;
    this.endNode = null;
    this.handlers = new Map;
    this.throttles = new Map;
    this.debouncers = new Map;
  }
  get isVirtual() {
    return this.kind === fragment_kind || this.kind === map_kind;
  }
  get parentNode() {
    return this.isVirtual ? this.node.parentNode : this.node;
  }
}
var insertMetadataChild = (kind, parent, node, index5, key) => {
  const child2 = new MetadataNode(kind, parent, node, key);
  node[meta] = child2;
  parent?.children.splice(index5, 0, child2);
  return child2;
};
var getPath = (node) => {
  let path = "";
  for (let current = node[meta];current.parent; current = current.parent) {
    const separator = current.parent && current.parent.kind === map_kind ? separator_subtree : separator_element;
    if (current.key) {
      path = `${separator}${current.key}${path}`;
    } else {
      const index5 = current.parent.children.indexOf(current);
      path = `${separator}${index5}${path}`;
    }
  }
  return path.slice(1);
};

class Reconciler {
  #root = null;
  #decodeEvent;
  #dispatch;
  #debug = false;
  constructor(root2, decodeEvent, dispatch2, { debug = false } = {}) {
    this.#root = root2;
    this.#decodeEvent = decodeEvent;
    this.#dispatch = dispatch2;
    this.#debug = debug;
  }
  mount(vdom) {
    insertMetadataChild(element_kind, null, this.#root, 0, null);
    this.#insertChild(this.#root, null, this.#root[meta], 0, vdom);
  }
  push(patch, memos2 = null) {
    this.#memos = memos2;
    this.#stack.push({ node: this.#root[meta], patch });
    this.#reconcile();
  }
  #memos;
  #stack = [];
  #reconcile() {
    const stack = this.#stack;
    while (stack.length) {
      let { node, patch } = stack.pop();
      const { path, changes, removed, children: childPatches } = patch;
      iterate(path, (index5) => {
        node = node.children[index5];
      });
      const { children: childNodes } = node;
      iterate(changes, (change) => this.#patch(node, change));
      if (removed) {
        this.#removeChildren(node, childNodes.length - removed, removed);
      }
      iterate(childPatches, (childPatch) => {
        const child2 = childNodes[childPatch.index | 0];
        this.#stack.push({ node: child2, patch: childPatch });
      });
    }
  }
  #patch(node, change) {
    switch (change.kind) {
      case replace_text_kind:
        this.#replaceText(node, change);
        break;
      case replace_inner_html_kind:
        this.#replaceInnerHtml(node, change);
        break;
      case update_kind:
        this.#update(node, change);
        break;
      case move_kind:
        this.#move(node, change);
        break;
      case remove_kind:
        this.#remove(node, change);
        break;
      case replace_kind:
        this.#replace(node, change);
        break;
      case insert_kind:
        this.#insert(node, change);
        break;
    }
  }
  #insert(parent, { children, before }) {
    const fragment3 = createDocumentFragment();
    const beforeEl = this.#getReference(parent, before);
    this.#insertChildren(fragment3, null, parent, before | 0, children);
    insertBefore(parent.parentNode, fragment3, beforeEl);
  }
  #replace(parent, { index: index5, with: child2 }) {
    this.#removeChildren(parent, index5 | 0, 1);
    const beforeEl = this.#getReference(parent, index5);
    this.#insertChild(parent.parentNode, beforeEl, parent, index5 | 0, child2);
  }
  #getReference(node, index5) {
    index5 = index5 | 0;
    const { children } = node;
    const childCount = children.length;
    if (index5 < childCount)
      return children[index5].node;
    if (node.endNode)
      return node.endNode;
    if (!node.isVirtual)
      return null;
    while (node.isVirtual && node.children.length) {
      if (node.endNode)
        return node.endNode.nextSibling;
      node = node.children[node.children.length - 1];
    }
    return node.node.nextSibling;
  }
  #move(parent, { key, before }) {
    before = before | 0;
    const { children, parentNode } = parent;
    const beforeEl = children[before].node;
    let prev = children[before];
    for (let i = before + 1;i < children.length; ++i) {
      const next = children[i];
      children[i] = prev;
      prev = next;
      if (next.key === key) {
        children[before] = next;
        break;
      }
    }
    this.#moveChild(parentNode, prev, beforeEl);
  }
  #moveChildren(domParent, children, beforeEl) {
    for (let i = 0;i < children.length; ++i) {
      this.#moveChild(domParent, children[i], beforeEl);
    }
  }
  #moveChild(domParent, child2, beforeEl) {
    moveBefore(domParent, child2.node, beforeEl);
    if (child2.isVirtual) {
      this.#moveChildren(domParent, child2.children, beforeEl);
    }
    if (child2.endNode) {
      moveBefore(domParent, child2.endNode, beforeEl);
    }
  }
  #remove(parent, { index: index5 }) {
    this.#removeChildren(parent, index5, 1);
  }
  #removeChildren(parent, index5, count) {
    const { children, parentNode } = parent;
    const deleted = children.splice(index5, count);
    for (let i = 0;i < deleted.length; ++i) {
      const child2 = deleted[i];
      const { node, endNode, isVirtual, children: nestedChildren } = child2;
      removeChild(parentNode, node);
      if (endNode) {
        removeChild(parentNode, endNode);
      }
      this.#removeDebouncers(child2);
      if (isVirtual) {
        deleted.push(...nestedChildren);
      }
    }
  }
  #removeDebouncers(node) {
    const { debouncers, children } = node;
    for (const { timeout } of debouncers.values()) {
      if (timeout) {
        clearTimeout(timeout);
      }
    }
    debouncers.clear();
    iterate(children, (child2) => this.#removeDebouncers(child2));
  }
  #update({ node, handlers, throttles, debouncers }, { added, removed }) {
    iterate(removed, ({ name: name2 }) => {
      if (handlers.delete(name2)) {
        removeEventListener(node, name2, handleEvent);
        this.#updateDebounceThrottle(throttles, name2, 0);
        this.#updateDebounceThrottle(debouncers, name2, 0);
      } else {
        removeAttribute(node, name2);
        SYNCED_ATTRIBUTES[name2]?.removed?.(node, name2);
      }
    });
    iterate(added, (attribute3) => this.#createAttribute(node, attribute3));
  }
  #replaceText({ node }, { content }) {
    setData(node, content ?? "");
  }
  #replaceInnerHtml({ node }, { inner_html }) {
    setInnerHtml(node, inner_html ?? "");
  }
  #insertChildren(domParent, beforeEl, metaParent, index5, children) {
    iterate(children, (child2) => this.#insertChild(domParent, beforeEl, metaParent, index5++, child2));
  }
  #insertChild(domParent, beforeEl, metaParent, index5, vnode) {
    switch (vnode.kind) {
      case element_kind: {
        const node = this.#createElement(metaParent, index5, vnode);
        this.#insertChildren(node, null, node[meta], 0, vnode.children);
        insertBefore(domParent, node, beforeEl);
        break;
      }
      case text_kind: {
        const node = this.#createTextNode(metaParent, index5, vnode);
        insertBefore(domParent, node, beforeEl);
        break;
      }
      case fragment_kind: {
        const marker = "lustre:fragment";
        const head = this.#createHead(marker, metaParent, index5, vnode);
        insertBefore(domParent, head, beforeEl);
        this.#insertChildren(domParent, beforeEl, head[meta], 0, vnode.children);
        if (this.#debug) {
          head[meta].endNode = createComment(` /${marker} `);
          insertBefore(domParent, head[meta].endNode, beforeEl);
        }
        break;
      }
      case unsafe_inner_html_kind: {
        const node = this.#createElement(metaParent, index5, vnode);
        this.#replaceInnerHtml({ node }, vnode);
        insertBefore(domParent, node, beforeEl);
        break;
      }
      case map_kind: {
        const head = this.#createHead("lustre:map", metaParent, index5, vnode);
        insertBefore(domParent, head, beforeEl);
        this.#insertChild(domParent, beforeEl, head[meta], 0, vnode.child);
        break;
      }
      case memo_kind: {
        const child2 = this.#memos?.get(vnode.view) ?? vnode.view();
        this.#insertChild(domParent, beforeEl, metaParent, index5, child2);
        break;
      }
    }
  }
  #createElement(parent, index5, { kind, key, tag, namespace, attributes }) {
    const node = createElementNS(namespace || NAMESPACE_HTML, tag);
    insertMetadataChild(kind, parent, node, index5, key);
    if (this.#debug && key) {
      setAttribute(node, "data-lustre-key", key);
    }
    iterate(attributes, (attribute3) => this.#createAttribute(node, attribute3));
    return node;
  }
  #createTextNode(parent, index5, { kind, key, content }) {
    const node = createTextNode(content ?? "");
    insertMetadataChild(kind, parent, node, index5, key);
    return node;
  }
  #createHead(marker, parent, index5, { kind, key }) {
    const node = this.#debug ? createComment(markerComment(marker, key)) : createTextNode("");
    insertMetadataChild(kind, parent, node, index5, key);
    return node;
  }
  #createAttribute(node, attribute3) {
    const { debouncers, handlers, throttles } = node[meta];
    const {
      kind,
      name: name2,
      value: value2,
      prevent_default: prevent,
      debounce: debounceDelay,
      throttle: throttleDelay
    } = attribute3;
    switch (kind) {
      case attribute_kind: {
        const valueOrDefault = value2 ?? "";
        if (name2 === "virtual:defaultValue") {
          node.defaultValue = valueOrDefault;
          return;
        } else if (name2 === "virtual:defaultChecked") {
          node.defaultChecked = true;
          return;
        } else if (name2 === "virtual:defaultSelected") {
          node.defaultSelected = true;
          return;
        }
        if (valueOrDefault !== getAttribute(node, name2)) {
          setAttribute(node, name2, valueOrDefault);
        }
        SYNCED_ATTRIBUTES[name2]?.added?.(node, valueOrDefault);
        break;
      }
      case property_kind:
        node[name2] = value2;
        break;
      case event_kind: {
        if (handlers.has(name2)) {
          removeEventListener(node, name2, handleEvent);
        }
        const passive = prevent.kind === never_kind;
        addEventListener(node, name2, handleEvent, { passive });
        this.#updateDebounceThrottle(throttles, name2, throttleDelay);
        this.#updateDebounceThrottle(debouncers, name2, debounceDelay);
        handlers.set(name2, (event3) => this.#handleEvent(attribute3, event3));
        break;
      }
    }
  }
  #updateDebounceThrottle(map11, name2, delay) {
    const debounceOrThrottle = map11.get(name2);
    if (delay > 0) {
      if (debounceOrThrottle) {
        debounceOrThrottle.delay = delay;
      } else {
        map11.set(name2, { delay });
      }
    } else if (debounceOrThrottle) {
      const { timeout } = debounceOrThrottle;
      if (timeout) {
        clearTimeout(timeout);
      }
      map11.delete(name2);
    }
  }
  #handleEvent(attribute3, event3) {
    const { currentTarget, type } = event3;
    const { debouncers, throttles } = currentTarget[meta];
    const path = getPath(currentTarget);
    const {
      prevent_default: prevent,
      stop_propagation: stop,
      include
    } = attribute3;
    if (prevent.kind === always_kind)
      event3.preventDefault();
    if (stop.kind === always_kind)
      event3.stopPropagation();
    if (type === "submit") {
      event3.detail ??= {};
      event3.detail.formData = [
        ...new FormData(event3.target, event3.submitter).entries()
      ];
    }
    const data2 = this.#decodeEvent(event3, path, type, include);
    const throttle = throttles.get(type);
    if (throttle) {
      const now = Date.now();
      const last = throttle.last || 0;
      if (now > last + throttle.delay) {
        throttle.last = now;
        throttle.lastEvent = event3;
        this.#dispatch(event3, data2);
      }
    }
    const debounce = debouncers.get(type);
    if (debounce) {
      clearTimeout(debounce.timeout);
      debounce.timeout = setTimeout2(() => {
        if (event3 === throttles.get(type)?.lastEvent)
          return;
        this.#dispatch(event3, data2);
      }, debounce.delay);
    }
    if (!throttle && !debounce) {
      this.#dispatch(event3, data2);
    }
  }
}
var markerComment = (marker, key) => {
  if (key) {
    return ` ${marker} key="${escape(key)}" `;
  } else {
    return ` ${marker} `;
  }
};
var handleEvent = (event3) => {
  const { currentTarget, type } = event3;
  const handler = currentTarget[meta].handlers.get(type);
  handler(event3);
};
var syncedBooleanAttribute = (name2) => {
  return {
    added(node) {
      node[name2] = true;
    },
    removed(node) {
      node[name2] = false;
    }
  };
};
var syncedAttribute = (name2) => {
  return {
    added(node, value2) {
      node[name2] = value2;
    }
  };
};
var SYNCED_ATTRIBUTES = {
  checked: syncedBooleanAttribute("checked"),
  selected: syncedBooleanAttribute("selected"),
  value: syncedAttribute("value"),
  autofocus: {
    added(node) {
      queueMicrotask(() => {
        node.focus?.();
      });
    }
  },
  autoplay: {
    added(node) {
      try {
        node.play?.();
      } catch (e) {
        console.error(e);
      }
    }
  }
};

// build/dev/javascript/lustre/lustre/element/keyed.mjs
function do_extract_keyed_children(loop$key_children_pairs, loop$keyed_children, loop$children) {
  while (true) {
    let key_children_pairs = loop$key_children_pairs;
    let keyed_children = loop$keyed_children;
    let children = loop$children;
    if (key_children_pairs instanceof Empty) {
      return [keyed_children, reverse(children)];
    } else {
      let rest = key_children_pairs.tail;
      let key = key_children_pairs.head[0];
      let element$1 = key_children_pairs.head[1];
      let keyed_element = to_keyed(key, element$1);
      let _block;
      if (key === "") {
        _block = keyed_children;
      } else {
        _block = insert2(keyed_children, key, keyed_element);
      }
      let keyed_children$1 = _block;
      let children$1 = prepend(keyed_element, children);
      loop$key_children_pairs = rest;
      loop$keyed_children = keyed_children$1;
      loop$children = children$1;
    }
  }
}
function extract_keyed_children(children) {
  return do_extract_keyed_children(children, empty3(), empty_list);
}
function element3(tag, attributes, children) {
  let $ = extract_keyed_children(children);
  let keyed_children = $[0];
  let children$1 = $[1];
  return element("", "", tag, attributes, children$1, keyed_children, false, is_void_html_element(tag, ""));
}
function namespaced2(namespace, tag, attributes, children) {
  let $ = extract_keyed_children(children);
  let keyed_children = $[0];
  let children$1 = $[1];
  return element("", namespace, tag, attributes, children$1, keyed_children, false, is_void_html_element(tag, namespace));
}
function fragment3(children) {
  let $ = extract_keyed_children(children);
  let keyed_children = $[0];
  let children$1 = $[1];
  return fragment("", children$1, keyed_children);
}

// build/dev/javascript/lustre/lustre/vdom/virtualise.ffi.mjs
var virtualise = (root2) => {
  const rootMeta = insertMetadataChild(element_kind, null, root2, 0, null);
  const { children } = virtualiseChildren(rootMeta, root2, root2.firstChild);
  if (children.length > 1) {
    const rootNodeMeta = insertMetadataChild(element_kind, null, root2, 0, null);
    rootMeta.kind = fragment_kind;
    rootMeta.node = globalThis.document.createTextNode("");
    rootMeta.parent = rootNodeMeta;
    rootNodeMeta.children.push(rootMeta);
    root2.insertBefore(rootMeta.node, root2.firstChild);
    return fragment3(toList3(children));
  }
  if (children.length === 1) {
    return children[0][1];
  }
  const placeholder2 = globalThis.document.createTextNode("");
  insertMetadataChild(text_kind, rootMeta, placeholder2, 0, null);
  root2.insertBefore(placeholder2, root2.firstChild);
  return none3();
};
var virtualiseChild = (meta2, domParent, child2, index5) => {
  if (child2.nodeType === COMMENT_NODE) {
    const data2 = child2.data.trim();
    if (data2.startsWith("lustre:fragment")) {
      return virtualiseFragment(meta2, domParent, child2, index5);
    }
    if (data2.startsWith("lustre:map")) {
      return virtualiseMap(meta2, domParent, child2, index5);
    }
    if (data2.startsWith("lustre:memo")) {
      return virtualiseMemo(meta2, domParent, child2, index5);
    }
    return null;
  }
  if (child2.nodeType === ELEMENT_NODE) {
    return virtualiseElement(meta2, child2, index5);
  }
  if (child2.nodeType === TEXT_NODE) {
    return virtualiseText(meta2, child2, index5);
  }
  return null;
};
var virtualiseElement = (metaParent, node, index5) => {
  const key = node.getAttribute("data-lustre-key") ?? "";
  if (key) {
    node.removeAttribute("data-lustre-key");
  }
  const meta2 = insertMetadataChild(element_kind, metaParent, node, index5, key);
  const tag = node.localName;
  const namespace = node.namespaceURI;
  const isHtmlElement = !namespace || namespace === NAMESPACE_HTML;
  if (isHtmlElement && INPUT_ELEMENTS.includes(tag)) {
    virtualiseInputEvents(tag, node);
  }
  const attributes = virtualiseAttributes(node);
  const { children } = virtualiseChildren(meta2, node, node.firstChild);
  const vnode = isHtmlElement ? element3(tag, attributes, toList3(children)) : namespaced2(namespace, tag, attributes, toList3(children));
  return childResult(key, vnode, node.nextSibling);
};
var virtualiseChildren = (meta2, domParent, childNode) => {
  const children = [];
  while (childNode && (childNode.nodeType !== COMMENT_NODE || childNode.data.trim() !== "/lustre:fragment")) {
    const child2 = virtualiseChild(meta2, domParent, childNode, children.length);
    if (child2) {
      children.push([child2.key, child2.vnode]);
      childNode = child2.next;
    } else {
      childNode = childNode.nextSibling;
    }
  }
  return { children, end: childNode };
};
var virtualiseText = (meta2, node, index5) => {
  insertMetadataChild(text_kind, meta2, node, index5, null);
  return childResult("", text2(node.data), node.nextSibling);
};
var virtualiseFragment = (metaParent, domParent, node, index5) => {
  const key = parseKey(node.data);
  const meta2 = insertMetadataChild(fragment_kind, metaParent, node, index5, key);
  const { children, end } = virtualiseChildren(meta2, domParent, node.nextSibling);
  meta2.endNode = end;
  const vnode = fragment3(toList3(children));
  return childResult(key, vnode, end?.nextSibling);
};
var virtualiseMap = (metaParent, domParent, node, index5) => {
  const key = parseKey(node.data);
  const meta2 = insertMetadataChild(map_kind, metaParent, node, index5, key);
  const child2 = virtualiseNextChild(meta2, domParent, node, 0);
  if (!child2)
    return null;
  const vnode = map10(child2.vnode, (x) => x);
  return childResult(key, vnode, child2.next);
};
var virtualiseMemo = (meta2, domParent, node, index5) => {
  const key = parseKey(node.data);
  const child2 = virtualiseNextChild(meta2, domParent, node, index5);
  if (!child2)
    return null;
  domParent.removeChild(node);
  const vnode = memo2(toList3([ref({})]), () => child2.vnode);
  return childResult(key, vnode, child2.next);
};
var virtualiseNextChild = (meta2, domParent, node, index5) => {
  while (true) {
    node = node.nextSibling;
    if (!node)
      return null;
    const child2 = virtualiseChild(meta2, domParent, node, index5);
    if (child2)
      return child2;
  }
};
var childResult = (key, vnode, next) => {
  return { key, vnode, next };
};
var virtualiseAttributes = (node) => {
  const attributes = [];
  for (let i = 0;i < node.attributes.length; i++) {
    const attr = node.attributes[i];
    if (attr.name !== "xmlns") {
      attributes.push(attribute2(attr.localName, attr.value));
    }
  }
  return toList3(attributes);
};
var INPUT_ELEMENTS = ["input", "select", "textarea"];
var virtualiseInputEvents = (tag, node) => {
  const value2 = node.value;
  const checked = node.checked;
  if (tag === "input" && node.type === "checkbox" && !checked)
    return;
  if (tag === "input" && node.type === "radio" && !checked)
    return;
  if (node.type !== "checkbox" && node.type !== "radio" && !value2)
    return;
  queueMicrotask(() => {
    node.value = value2;
    node.checked = checked;
    node.dispatchEvent(new Event("input", { bubbles: true }));
    node.dispatchEvent(new Event("change", { bubbles: true }));
    if (globalThis.document.activeElement !== node) {
      node.dispatchEvent(new Event("blur", { bubbles: true }));
    }
  });
};
var parseKey = (data2) => {
  const keyMatch = data2.match(/key="([^"]*)"/);
  if (!keyMatch)
    return "";
  return unescapeKey(keyMatch[1]);
};
var unescapeKey = (key) => {
  return key.replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&quot;/g, '"').replace(/&amp;/g, "&").replace(/&#39;/g, "'");
};
var toList3 = (arr) => arr.reduceRight((xs, x) => List$NonEmpty(x, xs), empty_list);

// build/dev/javascript/lustre/lustre/runtime/client/runtime.ffi.mjs
var is_browser = () => !!globalThis.document;
class Runtime {
  constructor(root2, [model, effects], view, update2, options) {
    this.root = root2;
    this.#model = model;
    this.#view = view;
    this.#update = update2;
    this.root.addEventListener("context-request", (event3) => {
      if (!(event3.context && event3.callback))
        return;
      if (!this.#contexts.has(event3.context))
        return;
      event3.stopImmediatePropagation();
      const context = this.#contexts.get(event3.context);
      if (event3.subscribe) {
        const unsubscribe2 = () => {
          context.subscribers = context.subscribers.filter((subscriber) => subscriber !== event3.callback);
        };
        context.subscribers.push([event3.callback, unsubscribe2]);
        event3.callback(context.value, unsubscribe2);
      } else {
        event3.callback(context.value);
      }
    });
    const decodeEvent = (event3, path, name2) => decode2(this.#cache, path, name2, event3);
    const dispatch2 = (event3, data2) => {
      const [cache, result] = dispatch(this.#cache, data2);
      this.#cache = cache;
      if (Result$isOk(result)) {
        const handler = Result$Ok$0(result);
        if (handler.stop_propagation)
          event3.stopPropagation();
        if (handler.prevent_default)
          event3.preventDefault();
        this.dispatch(handler.message, false);
      }
    };
    this.#reconciler = new Reconciler(this.root, decodeEvent, dispatch2, options);
    this.#vdom = virtualise(this.root);
    this.#cache = new$4();
    this.#handleEffects(effects);
    this.#render();
  }
  root = null;
  dispatch(message, shouldFlush = false) {
    if (this.#shouldQueue) {
      this.#queue.push(message);
    } else {
      const [model, effects] = this.#update(this.#model, message);
      this.#model = model;
      this.#scheduleRender(shouldFlush);
      this.#handleEffects(effects);
    }
  }
  emit(event3, data2) {
    const target2 = this.root.host ?? this.root;
    target2.dispatchEvent(new LustreEvent(event3, data2));
  }
  provide(key, value2) {
    if (!this.#contexts.has(key)) {
      this.#contexts.set(key, { value: value2, subscribers: [] });
    } else {
      const context = this.#contexts.get(key);
      if (isEqual2(context.value, value2)) {
        return;
      }
      context.value = value2;
      for (let i = context.subscribers.length - 1;i >= 0; i--) {
        const [subscriber, unsubscribe2] = context.subscribers[i];
        if (!subscriber) {
          context.subscribers.splice(i, 1);
          continue;
        }
        subscriber(value2, unsubscribe2);
      }
    }
  }
  subscribe(key, decoder) {
    if (!key)
      return;
    this.#contextSubscriptions.get(key)?.();
    const target2 = this.root.host ?? this.root;
    target2.dispatchEvent(new ContextRequestEvent(key, (value2, unsubscribe2) => {
      const previousUnsubscribe = this.#contextSubscriptions.get(key);
      if (previousUnsubscribe !== unsubscribe2) {
        previousUnsubscribe?.();
      }
      const decoded = run(value2, decoder);
      this.#contextSubscriptions.set(key, unsubscribe2);
      if (Result$isOk(decoded)) {
        this.dispatch(Result$Ok$0(decoded), true);
      }
    }, true));
  }
  unsubscribe(key) {
    const unsubscribe2 = this.#contextSubscriptions.get(key);
    if (unsubscribe2) {
      unsubscribe2();
      this.#contextSubscriptions.delete(key);
    }
  }
  unsubscribeAll() {
    for (const [_, unsubscribe2] of this.#contextSubscriptions) {
      unsubscribe2?.();
    }
    this.#contextSubscriptions.clear();
  }
  #model;
  #view;
  #update;
  #vdom;
  #cache;
  #reconciler;
  #contexts = new Map;
  #contextSubscriptions = new Map;
  #shouldQueue = false;
  #queue = [];
  #beforePaint = empty_list;
  #afterPaint = empty_list;
  #renderTimer = null;
  #actions = {
    dispatch: (message) => this.dispatch(message),
    emit: (event3, data2) => this.emit(event3, data2),
    select: () => {},
    root: () => this.root,
    provide: (key, value2) => this.provide(key, value2),
    subscribe: (key, decoder) => this.subscribe(key, decoder),
    unsubscribe: (key) => this.unsubscribe(key)
  };
  #scheduleRender(shouldFlush = false) {
    if (this.#renderTimer)
      return;
    if (shouldFlush) {
      this.#renderTimer = "sync";
      queueMicrotask(() => this.#render());
    } else {
      this.#renderTimer = window.requestAnimationFrame(() => this.#render());
    }
  }
  #handleEffects(effects) {
    this.#shouldQueue = true;
    let updateCalledDuringEffects = false;
    while (true) {
      iterate(effects.synchronous, (effect) => effect(this.#actions));
      this.#beforePaint = append4(this.#beforePaint, effects.before_paint);
      this.#afterPaint = append4(this.#afterPaint, effects.after_paint);
      if (!this.#queue.length)
        break;
      const message = this.#queue.shift();
      [this.#model, effects] = this.#update(this.#model, message);
      updateCalledDuringEffects = true;
    }
    this.#shouldQueue = false;
    return updateCalledDuringEffects;
  }
  #handleAsyncEffects(effects) {
    if (this.#handleEffects(effects)) {
      this.#scheduleRender(true);
    }
  }
  #render() {
    this.#renderTimer = null;
    const next = this.#view(this.#model);
    const { patch, cache } = diff(this.#cache, this.#vdom, next);
    this.#cache = cache;
    this.#vdom = next;
    this.#reconciler.push(patch, memos(cache));
    if (List$isNonEmpty(this.#beforePaint)) {
      const effects = makeEffect(this.#beforePaint);
      this.#beforePaint = empty_list;
      queueMicrotask(() => this.#handleAsyncEffects(effects));
    }
    if (List$isNonEmpty(this.#afterPaint)) {
      const effects = makeEffect(this.#afterPaint);
      this.#afterPaint = empty_list;
      window.requestAnimationFrame(() => this.#handleAsyncEffects(effects));
    }
  }
}
function makeEffect(synchronous) {
  return {
    synchronous,
    after_paint: empty_list,
    before_paint: empty_list
  };
}
var copiedStyleSheets = new WeakMap;
class ContextRequestEvent extends Event {
  constructor(context, callback, subscribe2) {
    super("context-request", { bubbles: true, composed: true });
    this.context = context;
    this.callback = callback;
    this.subscribe = subscribe2;
  }
}

class LustreEvent extends CustomEvent {
  isLustreEvent = true;
  constructor(name2, detail) {
    super(name2, { detail, bubbles: true, composed: true });
  }
}

// build/dev/javascript/lustre/lustre/runtime/client/spa.ffi.mjs
class Spa {
  #runtime;
  constructor(root2, [init, effects], update2, view) {
    this.#runtime = new Runtime(root2, [init, effects], view, update2);
  }
  send(message) {
    if (Message$isEffectDispatchedMessage(message)) {
      this.dispatch(message.message, false);
    } else if (Message$isEffectEmitEvent(message)) {
      this.emit(message.name, message.data);
    } else if (Message$isSystemRequestedShutdown(message)) {}
  }
  dispatch(message) {
    this.#runtime.dispatch(message);
  }
  emit(event3, data2) {
    this.#runtime.emit(event3, data2);
  }
}
var start = ({ init, update: update2, view }, selector, flags) => {
  if (!is_browser())
    return Result$Error(Error$NotABrowser());
  const root2 = selector instanceof HTMLElement ? selector : globalThis.document.querySelector(selector);
  if (!root2)
    return Result$Error(Error$ElementNotFound(selector));
  return Result$Ok(new Spa(root2, init(flags), update2, view));
};

// build/dev/javascript/lustre/lustre/runtime/server/runtime.ffi.mjs
class Runtime2 {
  #model;
  #update;
  #view;
  #config;
  #vdom;
  #cache;
  #providers = make();
  #callbacks = /* @__PURE__ */ new Set;
  constructor(_, init, update2, view, config, start_arguments) {
    const [model, effects] = init(start_arguments);
    this.#model = model;
    this.#update = update2;
    this.#view = view;
    this.#config = config;
    this.#vdom = this.#view(this.#model);
    this.#cache = from_node(this.#vdom);
    this.#handle_effect(effects);
  }
  send(message) {
    if (Message$isClientDispatchedMessage(message)) {
      const { message: message2 } = message2;
      const next = this.#handle_client_message(message2);
      const diff2 = diff(this.#cache, this.#vdom, next);
      this.#vdom = next;
      this.#cache = diff2.cache;
      this.broadcast(reconcile(diff2.patch, memos(diff2.cache)));
    } else if (Message$isClientRegisteredCallback(message)) {
      const { callback } = message;
      this.#callbacks.add(callback);
      callback(mount(this.#config.open_shadow_root, this.#config.adopt_styles, keys(this.#config.attributes), keys(this.#config.properties), keys(this.#config.contexts), this.#providers, this.#vdom, memos(this.#cache)));
      if (Option$isSome(this.#config.on_connect)) {
        this.#dispatch(Option$Some$0(this.#config.on_connect));
      }
    } else if (Message$isClientDeregisteredCallback(message)) {
      const { callback } = message;
      this.#callbacks.delete(callback);
      if (Option$isSome(this.#config.on_disconnect)) {
        this.#dispatch(Option$Some$0(this.#config.on_disconnect));
      }
    } else if (Message$isEffectDispatchedMessage(message)) {
      const { message: message2 } = message2;
      const [model, effect] = this.#update(this.#model, message2);
      const next = this.#view(model);
      const diff2 = diff(this.#cache, this.#vdom, next);
      this.#handle_effect(effect);
      this.#model = model;
      this.#vdom = next;
      this.#cache = diff2.cache;
      this.broadcast(reconcile(diff2.patch, memos(diff2.cache)));
    } else if (Message$isEffectEmitEvent(message)) {
      const { name: name2, data: data2 } = message;
      this.broadcast(emit(name2, data2));
    } else if (Message$isEffectProvidedValue(message)) {
      const { key, value: value2 } = message;
      const existing = get(this.#providers, key);
      if (Result$isOk(existing) && isEqual2(Result$Ok$0(existing), value2)) {
        return;
      }
      this.#providers = insert(this.#providers, key, value2);
      this.broadcast(provide(key, value2));
    } else if (Message$isEffectRequestedContextSubscription(message)) {
      const { key, decoder } = message;
      this.broadcast(subscribe(key));
      this.#config.contexts = insert(this.#config.contexts, key, decoder);
    } else if (Message$isEffectRemovedContextSubscription(message)) {
      const { key } = message;
      this.broadcast(unsubscribe(key));
      this.#config.contexts = undefined(this.#config.contexts, key);
    } else if (Message$isSystemRequestedShutdown(message)) {
      this.#model = null;
      this.#update = null;
      this.#view = null;
      this.#config = null;
      this.#vdom = null;
      this.#cache = null;
      this.#providers = null;
      this.#callbacks.clear();
    }
  }
  broadcast(message) {
    for (const callback of this.#callbacks) {
      callback(message);
    }
  }
  #handle_client_message(message) {
    if (ServerMessage$isBatch(message)) {
      const { messages } = message;
      let model = this.#model;
      let effect = none2();
      for (let list4 = messages;List$NonEmpty$rest(list4); list4 = List$NonEmpty$rest(list4)) {
        const result = this.#handle_client_message(List$NonEmpty$first(list4));
        if (Result$isOk(result)) {
          model = Result$Ok$0(result)[0];
          effect = batch(toList2([effect, Result$Ok$0(result)[1]]));
          break;
        }
      }
      this.#handle_effect(effect);
      this.#model = model;
      return this.#view(model);
    } else if (ServerMessage$isAttributeChanged(message)) {
      const { name: name2, value: value2 } = message;
      const result = this.#handle_attribute_change(name2, value2);
      if (!Result$isOk(result)) {
        return this.#vdom;
      }
      return this.#dispatch(Result$Ok$0(result));
    } else if (ServerMessage$isPropertyChanged(message)) {
      const { name: name2, value: value2 } = message;
      const result = this.#handle_properties_change(name2, value2);
      if (!Result$isOk(result)) {
        return this.#vdom;
      }
      return this.#dispatch(Result$Ok$0(result));
    } else if (ServerMessage$isEventFired(message)) {
      const { path, name: name2, event: event3 } = message2;
      const [cache, result] = handle(this.#cache, path, name2, event3);
      this.#cache = cache;
      if (!Result$isOk(result)) {
        return this.#vdom;
      }
      const { message: message2 } = Result$Ok$0(result);
      return this.#dispatch(message2);
    } else if (ServerMessage$isContextProvided(message)) {
      const { key, value: value2 } = message;
      let result = get(this.#config.contexts, key);
      if (!Result$isOk(result)) {
        return this.#vdom;
      }
      result = run(value2, Result$Ok$0(result));
      if (!Result$isOk(result)) {
        return this.#vdom;
      }
      return this.#dispatch(Result$Ok$0(result));
    }
  }
  #dispatch(message) {
    const [model, effects] = this.#update(this.#model, message);
    this.#handle_effect(effects);
    this.#model = model;
    return this.#view(this.#model);
  }
  #handle_attribute_change(name2, value2) {
    const result = get(this.#config.attributes, name2);
    if (!Result$isOk(result)) {
      return result;
    }
    return Result$Ok$0(result)(value2);
  }
  #handle_properties_change(name2, value2) {
    const result = get(this.#config.properties, name2);
    if (!Result$isOk(result)) {
      return result;
    }
    return Result$Ok$0(result)(value2);
  }
  #handle_effect(effect) {
    const dispatch2 = (message) => this.send(Message$EffectDispatchedMessage(message));
    const emit2 = (name2, data2) => this.send(Message$EffectEmitEvent(name2, data2));
    const select = () => {
      return;
    };
    const internals = () => {
      return;
    };
    const provide2 = (key, value2) => this.send(Message$EffectProvidedValue(key, value2));
    const subscribe2 = (key, decoder) => this.send(Message$EffectRequestedContextSubscription(key, decoder));
    const unsubscribe2 = (key) => this.send(Message$EffectRemovedContextSubscription(key));
    globalThis.queueMicrotask(() => {
      perform(effect, dispatch2, emit2, select, internals, provide2, subscribe2, unsubscribe2);
    });
  }
}

// build/dev/javascript/lustre/lustre.mjs
class ElementNotFound extends CustomType {
  constructor(selector) {
    super();
    this.selector = selector;
  }
}
var Error$ElementNotFound = (selector) => new ElementNotFound(selector);
class NotABrowser extends CustomType {
}
var Error$NotABrowser$const = new NotABrowser;
var Error$NotABrowser = () => Error$NotABrowser$const;
function application(init, update2, view) {
  return new App(Option$None$const, init, update2, view, default_config);
}
function start4(app, selector, arguments$) {
  return guard(!is_browser(), new Error2(Error$NotABrowser$const), () => {
    return start(app, selector, arguments$);
  });
}
// build/dev/javascript/plinth/clipboard_ffi.mjs
async function writeText(clipText) {
  try {
    return Result$Ok(await globalThis.navigator.clipboard.writeText(clipText));
  } catch (error) {
    return Result$Error(error.toString());
  }
}

// build/dev/javascript/gleam_http/gleam/http/request.mjs
class Request extends CustomType {
  constructor(method2, headers, body, scheme, host, port, path, query) {
    super();
    this.method = method2;
    this.headers = headers;
    this.body = body;
    this.scheme = scheme;
    this.host = host;
    this.port = port;
    this.path = path;
    this.query = query;
  }
}
function to_uri(request) {
  return new Uri(new Some(scheme_to_string(request.scheme)), Option$None$const, new Some(request.host), request.port, request.path, request.query, Option$None$const);
}
function from_uri(uri) {
  return try$((() => {
    let _pipe = uri.scheme;
    let _pipe$1 = unwrap(_pipe, "");
    return scheme_from_string(_pipe$1);
  })(), (scheme) => {
    return try$((() => {
      let _pipe = uri.host;
      return to_result(_pipe, undefined);
    })(), (host) => {
      let req = new Request(Method$Get$const, List$Empty$const, "", scheme, host, uri.port, uri.path, uri.query);
      return new Ok2(req);
    });
  });
}
function set_header2(request, key, value2) {
  let headers = key_set(request.headers, lowercase(key), value2);
  return new Request(request.method, headers, request.body, request.scheme, request.host, request.port, request.path, request.query);
}
function set_body2(req, body) {
  return new Request(req.method, req.headers, body, req.scheme, req.host, req.port, req.path, req.query);
}
function set_method(req, method2) {
  return new Request(method2, req.headers, req.body, req.scheme, req.host, req.port, req.path, req.query);
}
// build/dev/javascript/gleam_fetch/gleam_fetch_ffi.mjs
async function raw_send(request) {
  try {
    return Result$Ok(await fetch(request));
  } catch (error) {
    return Result$Error(FetchError$NetworkError(error.toString()));
  }
}
function from_fetch_response(response) {
  let headers = [...response.headers].reverse();
  return Response$Response(response.status, arrayToList2(headers), response);
}
function request_common(request) {
  let url = to_string3(to_uri(request));
  let method2 = method_to_string(request.method).toUpperCase();
  let options = {
    headers: make_headers(request.headers),
    method: method2
  };
  return [url, options];
}
function to_fetch_request(request) {
  let [url, options] = request_common(request);
  if (options.method !== "GET" && options.method !== "HEAD")
    options.body = request.body;
  return new globalThis.Request(url, options);
}
function make_headers(headersList) {
  let headers = new globalThis.Headers;
  for (let [k, v] of headersList)
    headers.append(k.toLowerCase(), v);
  return headers;
}
async function read_text_body(response) {
  let body;
  try {
    body = await response.body.text();
  } catch (error) {
    return Result$Error(FetchError$UnableToReadBody());
  }
  return Result$Ok(map6(response, () => body));
}
function arrayToList2(array3) {
  let list4 = List$Empty();
  for (const element4 of array3) {
    list4 = List$NonEmpty(element4, list4);
  }
  return list4;
}

// build/dev/javascript/gleam_fetch/gleam/fetch.mjs
class NetworkError extends CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
var FetchError$NetworkError = ($0) => new NetworkError($0);
class UnableToReadBody extends CustomType {
}
var FetchError$UnableToReadBody$const = new UnableToReadBody;
var FetchError$UnableToReadBody = () => FetchError$UnableToReadBody$const;
class InvalidJsonBody extends CustomType {
}
var FetchError$InvalidJsonBody$const = new InvalidJsonBody;
function send2(request) {
  let _pipe = request;
  let _pipe$1 = to_fetch_request(_pipe);
  let _pipe$2 = raw_send(_pipe$1);
  return try_await(_pipe$2, (resp) => {
    return resolve(new Ok2(from_fetch_response(resp)));
  });
}

// build/dev/javascript/gleam_stdlib/gleam/pair.mjs
function new$5(first, second) {
  return [first, second];
}
// build/dev/javascript/rsvp/rsvp.ffi.mjs
var from_relative_url = (url_string) => {
  if (!globalThis.location)
    return new Error2(undefined);
  const url = new URL(url_string, globalThis.location.href);
  const uri = uri_from_url(url);
  return new Ok2(uri);
};
var uri_from_url = (url) => {
  const optional2 = (value2) => value2 ? new Some(value2) : new None;
  return new Uri(optional2(url.protocol?.slice(0, -1)), new None, optional2(url.hostname), optional2(url.port && Number(url.port)), url.pathname, optional2(url.search?.slice(1)), optional2(url.hash?.slice(1)));
};

// build/dev/javascript/rsvp/rsvp.mjs
class BadBody extends CustomType {
}
var Error$BadBody$const = new BadBody;
class BadUrl extends CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
class HttpError extends CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
class JsonError extends CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
class NetworkError2 extends CustomType {
}
var Error$NetworkError$const = new NetworkError2;
class UnhandledResponse extends CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
class Handler2 extends CustomType {
  constructor(run2) {
    super();
    this.run = run2;
  }
}
function decode_json_body(response, decoder) {
  let _pipe = response.body;
  let _pipe$1 = parse2(_pipe, decoder);
  return map_error(_pipe$1, (var0) => {
    return new JsonError(var0);
  });
}
function expect_ok_response(handler) {
  return new Handler2((result) => {
    return handler(try$(result, (response) => {
      let $ = response.status;
      let code = $;
      if (code >= 200 && code < 300) {
        return new Ok2(response);
      } else {
        let code$1 = $;
        if (code$1 >= 400 && code$1 < 600) {
          return new Error2(new HttpError(response));
        } else {
          return new Error2(new UnhandledResponse(response));
        }
      }
    }));
  });
}
function expect_json_response(handler) {
  return expect_ok_response((result) => {
    return handler(try$(result, (response) => {
      let $ = get_header(response, "content-type");
      if ($ instanceof Ok2) {
        let $1 = $[0];
        if ($1 === "application/json") {
          return new Ok2(response);
        } else if ($1.startsWith("application/json;")) {
          return new Ok2(response);
        } else {
          return new Error2(new UnhandledResponse(response));
        }
      } else {
        return new Error2(new UnhandledResponse(response));
      }
    }));
  });
}
function expect_json(decoder, handler) {
  return expect_json_response((result) => {
    let _pipe = result;
    let _pipe$1 = try$(_pipe, (_capture) => {
      return decode_json_body(_capture, decoder);
    });
    return handler(_pipe$1);
  });
}
function reject(err, handler) {
  return from2((dispatch2) => {
    let _pipe = new Error2(err);
    let _pipe$1 = handler.run(_pipe);
    return dispatch2(_pipe$1);
  });
}
function do_send(request, handler) {
  return from2((dispatch2) => {
    let _pipe = send2(request);
    let _pipe$1 = try_await(_pipe, read_text_body);
    let _pipe$2 = map_promise(_pipe$1, (_capture) => {
      return map_error(_capture, (error) => {
        if (error instanceof NetworkError) {
          return Error$NetworkError$const;
        } else if (error instanceof UnableToReadBody) {
          return Error$BadBody$const;
        } else {
          return Error$BadBody$const;
        }
      });
    });
    let _pipe$3 = rescue(_pipe$2, (_) => {
      return new Error2(Error$NetworkError$const);
    });
    let _pipe$4 = map_promise(_pipe$3, handler.run);
    tap(_pipe$4, dispatch2);
    return;
  });
}
function send3(request, handler) {
  return do_send(request, handler);
}
function to_uri2(uri_string) {
  let _block;
  if (uri_string.startsWith("./")) {
    _block = from_relative_url(uri_string);
  } else if (uri_string.charCodeAt(0) === 47) {
    _block = from_relative_url(uri_string);
  } else {
    _block = parse3(uri_string);
  }
  let _pipe = _block;
  return replace_error(_pipe, new BadUrl(uri_string));
}
function get3(url, handler) {
  let $ = to_uri2(url);
  if ($ instanceof Ok2) {
    let uri = $[0];
    let $1 = from_uri(uri);
    if ($1 instanceof Ok2) {
      let request = $1[0];
      return send3(request, handler);
    } else {
      return reject(new BadUrl(url), handler);
    }
  } else {
    let err = $[0];
    return reject(err, handler);
  }
}
function post(url, body, handler) {
  let $ = to_uri2(url);
  if ($ instanceof Ok2) {
    let uri = $[0];
    let $1 = from_uri(uri);
    if ($1 instanceof Ok2) {
      let request = $1[0];
      let _pipe = request;
      let _pipe$1 = set_method(_pipe, Method$Post$const);
      let _pipe$2 = set_header2(_pipe$1, "content-type", "application/json");
      let _pipe$3 = set_body2(_pipe$2, to_string2(body));
      return send3(_pipe$3, handler);
    } else {
      return reject(new BadUrl(url), handler);
    }
  } else {
    let err = $[0];
    return reject(err, handler);
  }
}
function patch(url, body, handler) {
  let $ = to_uri2(url);
  if ($ instanceof Ok2) {
    let uri = $[0];
    let $1 = from_uri(uri);
    if ($1 instanceof Ok2) {
      let request = $1[0];
      let _pipe = request;
      let _pipe$1 = set_method(_pipe, Method$Patch$const);
      let _pipe$2 = set_header2(_pipe$1, "content-type", "application/json");
      let _pipe$3 = set_body2(_pipe$2, to_string2(body));
      return send3(_pipe$3, handler);
    } else {
      return reject(new BadUrl(url), handler);
    }
  } else {
    let err = $[0];
    return reject(err, handler);
  }
}
function delete$2(url, body, handler) {
  let $ = to_uri2(url);
  if ($ instanceof Ok2) {
    let uri = $[0];
    let $1 = from_uri(uri);
    if ($1 instanceof Ok2) {
      let request = $1[0];
      let _pipe = request;
      let _pipe$1 = set_method(_pipe, Method$Delete$const);
      let _pipe$2 = set_header2(_pipe$1, "content-type", "application/json");
      let _pipe$3 = set_body2(_pipe$2, to_string2(body));
      return send3(_pipe$3, handler);
    } else {
      return reject(new BadUrl(url), handler);
    }
  } else {
    let err = $[0];
    return reject(err, handler);
  }
}
// build/dev/javascript/gleam_time/gleam/time/duration.mjs
class Duration extends CustomType {
  constructor(seconds, nanoseconds) {
    super();
    this.seconds = seconds;
    this.nanoseconds = nanoseconds;
  }
}

class Nanosecond extends CustomType {
}
var Unit$Nanosecond$const = new Nanosecond;
class Microsecond extends CustomType {
}
var Unit$Microsecond$const = new Microsecond;
class Millisecond extends CustomType {
}
var Unit$Millisecond$const = new Millisecond;
class Second extends CustomType {
}
var Unit$Second$const = new Second;
class Minute extends CustomType {
}
var Unit$Minute$const = new Minute;
class Hour extends CustomType {
}
var Unit$Hour$const = new Hour;
class Day extends CustomType {
}
var Unit$Day$const = new Day;
class Week extends CustomType {
}
var Unit$Week$const = new Week;
class Month extends CustomType {
}
var Unit$Month$const = new Month;
class Year extends CustomType {
}
var Unit$Year$const = new Year;
var empty4 = /* @__PURE__ */ new Duration(0, 0);
function seconds(amount) {
  return new Duration(amount, 0);
}
function to_seconds(duration) {
  let seconds$1 = identity(duration.seconds);
  let nanoseconds$1 = identity(duration.nanoseconds);
  return seconds$1 + nanoseconds$1 / 1e9;
}

// build/dev/javascript/gleam_time/gleam_time_ffi.mjs
function local_time_offset_seconds() {
  return new Date().getTimezoneOffset() * -60;
}

// build/dev/javascript/gleam_time/gleam/time/calendar.mjs
class Date2 extends CustomType {
  constructor(year, month, day) {
    super();
    this.year = year;
    this.month = month;
    this.day = day;
  }
}
class TimeOfDay extends CustomType {
  constructor(hours, minutes, seconds2, nanoseconds) {
    super();
    this.hours = hours;
    this.minutes = minutes;
    this.seconds = seconds2;
    this.nanoseconds = nanoseconds;
  }
}
class January extends CustomType {
}
var Month$January$const = new January;
class February extends CustomType {
}
var Month$February$const = new February;
class March extends CustomType {
}
var Month$March$const = new March;
class April extends CustomType {
}
var Month$April$const = new April;
class May extends CustomType {
}
var Month$May$const = new May;
class June extends CustomType {
}
var Month$June$const = new June;
class July extends CustomType {
}
var Month$July$const = new July;
class August extends CustomType {
}
var Month$August$const = new August;
class September extends CustomType {
}
var Month$September$const = new September;
class October extends CustomType {
}
var Month$October$const = new October;
class November extends CustomType {
}
var Month$November$const = new November;
class December extends CustomType {
}
var Month$December$const = new December;
var utc_offset = empty4;
function local_offset() {
  return seconds(local_time_offset_seconds());
}
function month_to_string(month) {
  if (month instanceof January) {
    return "January";
  } else if (month instanceof February) {
    return "February";
  } else if (month instanceof March) {
    return "March";
  } else if (month instanceof April) {
    return "April";
  } else if (month instanceof May) {
    return "May";
  } else if (month instanceof June) {
    return "June";
  } else if (month instanceof July) {
    return "July";
  } else if (month instanceof August) {
    return "August";
  } else if (month instanceof September) {
    return "September";
  } else if (month instanceof October) {
    return "October";
  } else if (month instanceof November) {
    return "November";
  } else {
    return "December";
  }
}

// build/dev/javascript/gleam_time/gleam/time/timestamp.mjs
class Timestamp extends CustomType {
  constructor(seconds2, nanoseconds2) {
    super();
    this.seconds = seconds2;
    this.nanoseconds = nanoseconds2;
  }
}
function floored_div(numerator, denominator) {
  let n = divideFloat(identity(numerator), denominator);
  return round(floor(n));
}
function modulo2(n, m) {
  let $ = modulo(n, m);
  if ($ instanceof Ok2) {
    let n$1 = $[0];
    return n$1;
  } else {
    return 0;
  }
}
function to_civil(minutes) {
  let raw_day = floored_div(minutes, 60 * 24) + 719468;
  let _block;
  let $ = raw_day >= 0;
  if ($) {
    _block = globalThis.Math.trunc(raw_day / 146097);
  } else {
    _block = globalThis.Math.trunc((raw_day - 146096) / 146097);
  }
  let era = _block;
  let day_of_era = raw_day - era * 146097;
  let year_of_era = globalThis.Math.trunc((day_of_era - globalThis.Math.trunc(day_of_era / 1460) + globalThis.Math.trunc(day_of_era / 36524) - globalThis.Math.trunc(day_of_era / 146096)) / 365);
  let year = year_of_era + era * 400;
  let day_of_year = day_of_era - (365 * year_of_era + globalThis.Math.trunc(year_of_era / 4) - globalThis.Math.trunc(year_of_era / 100));
  let mp = globalThis.Math.trunc((5 * day_of_year + 2) / 153);
  let _block$1;
  let $1 = mp < 10;
  if ($1) {
    _block$1 = mp + 3;
  } else {
    _block$1 = mp - 9;
  }
  let month = _block$1;
  let day = day_of_year - globalThis.Math.trunc((153 * mp + 2) / 5) + 1;
  let _block$2;
  let $2 = month <= 2;
  if ($2) {
    _block$2 = year + 1;
  } else {
    _block$2 = year;
  }
  let year$1 = _block$2;
  return [year$1, month, day];
}
function to_calendar_from_offset(timestamp, offset) {
  let total = timestamp.seconds + offset * 60;
  let seconds2 = modulo2(total, 60);
  let total_minutes = floored_div(total, 60);
  let minutes = globalThis.Math.trunc(modulo2(total, 60 * 60) / 60);
  let hours = divideInt(modulo2(total, 24 * 60 * 60), 60 * 60);
  let $ = to_civil(total_minutes);
  let year = $[0];
  let month = $[1];
  let day = $[2];
  return [year, month, day, hours, minutes, seconds2];
}
function duration_to_minutes(duration) {
  return round(to_seconds(duration) / 60);
}
function to_calendar(timestamp, offset) {
  let offset$1 = duration_to_minutes(offset);
  let $ = to_calendar_from_offset(timestamp, offset$1);
  let year = $[0];
  let month = $[1];
  let day = $[2];
  let hours = $[3];
  let minutes = $[4];
  let seconds2 = $[5];
  let _block;
  if (month === 1) {
    _block = Month$January$const;
  } else if (month === 2) {
    _block = Month$February$const;
  } else if (month === 3) {
    _block = Month$March$const;
  } else if (month === 4) {
    _block = Month$April$const;
  } else if (month === 5) {
    _block = Month$May$const;
  } else if (month === 6) {
    _block = Month$June$const;
  } else if (month === 7) {
    _block = Month$July$const;
  } else if (month === 8) {
    _block = Month$August$const;
  } else if (month === 9) {
    _block = Month$September$const;
  } else if (month === 10) {
    _block = Month$October$const;
  } else if (month === 11) {
    _block = Month$November$const;
  } else {
    _block = Month$December$const;
  }
  let month$1 = _block;
  let nanoseconds2 = timestamp.nanoseconds;
  let date = new Date2(year, month$1, day);
  let time = new TimeOfDay(hours, minutes, seconds2, nanoseconds2);
  return [date, time];
}
function from_unix_seconds(seconds2) {
  return new Timestamp(seconds2, 0);
}
// build/dev/javascript/shared/shared.mjs
class Pagination extends CustomType {
  constructor(page, limit, total, total_pages) {
    super();
    this.page = page;
    this.limit = limit;
    this.total = total;
    this.total_pages = total_pages;
  }
}
class Muted extends CustomType {
}
var ModAction$Muted$const = new Muted;
class Banned extends CustomType {
}
var ModAction$Banned$const = new Banned;
class AuthUser extends CustomType {
  constructor(id2, username, email, role_level, mod_action, created_at) {
    super();
    this.id = id2;
    this.username = username;
    this.email = email;
    this.role_level = role_level;
    this.mod_action = mod_action;
    this.created_at = created_at;
  }
}
class LinkPreview extends CustomType {
  constructor(url, domain, site_name, title, description, image_url, favicon_url) {
    super();
    this.url = url;
    this.domain = domain;
    this.site_name = site_name;
    this.title = title;
    this.description = description;
    this.image_url = image_url;
    this.favicon_url = favicon_url;
  }
}
class UserProfile extends CustomType {
  constructor(username, id2, followees, created_at, posts, pagination) {
    super();
    this.username = username;
    this.id = id2;
    this.followees = followees;
    this.created_at = created_at;
    this.posts = posts;
    this.pagination = pagination;
  }
}
class UserSearchResult extends CustomType {
  constructor(id2, username, is_following) {
    super();
    this.id = id2;
    this.username = username;
    this.is_following = is_following;
  }
}
class UserPost extends CustomType {
  constructor(id2, created_at, title, body, link, image_url, preview) {
    super();
    this.id = id2;
    this.created_at = created_at;
    this.title = title;
    this.body = body;
    this.link = link;
    this.image_url = image_url;
    this.preview = preview;
  }
}
class FollowedUserPost extends CustomType {
  constructor(post_id, title, body, link, image_url, created_at, username, author_id, preview) {
    super();
    this.post_id = post_id;
    this.title = title;
    this.body = body;
    this.link = link;
    this.image_url = image_url;
    this.created_at = created_at;
    this.username = username;
    this.author_id = author_id;
    this.preview = preview;
  }
}
class PaginatedPosts extends CustomType {
  constructor(posts, pagination) {
    super();
    this.posts = posts;
    this.pagination = pagination;
  }
}
class Report extends CustomType {
  constructor(id2, reporter, reportee, reason, status, created_at) {
    super();
    this.id = id2;
    this.reporter = reporter;
    this.reportee = reportee;
    this.reason = reason;
    this.status = status;
    this.created_at = created_at;
  }
}
var default_page_size = 20;
var username_min_length = 3;
var username_max_length = 255;
var password_min_length = 5;
var password_max_length = 72;
var email_max_length = 255;
var post_title_max_length = 200;
var post_body_max_length = 5000;
var post_image_max_bytes = 31457280;
var admin_level = 2;
var report_reason = /* @__PURE__ */ prepend("Spam", prepend("Child Safety", List$Empty$const));
function pagination_from_total(page, limit, total) {
  let _block;
  let $ = limit < 1;
  if ($) {
    _block = default_page_size;
  } else {
    _block = limit;
  }
  let safe_limit = _block;
  let _block$1;
  let $1 = page < 1;
  if ($1) {
    _block$1 = 1;
  } else {
    _block$1 = page;
  }
  let safe_page = _block$1;
  let _block$2;
  let $2 = total < 0;
  if ($2) {
    _block$2 = 0;
  } else {
    _block$2 = total;
  }
  let safe_total = _block$2;
  let _block$3;
  let $3 = safe_total === 0;
  if ($3) {
    _block$3 = 0;
  } else {
    _block$3 = divideInt(safe_total + safe_limit - 1, safe_limit);
  }
  let total_pages = _block$3;
  return new Pagination(safe_page, safe_limit, safe_total, total_pages);
}
function pagination_decoder() {
  return field("page", int2, (page) => {
    return field("limit", int2, (limit) => {
      return field("total", int2, (total) => {
        return field("total_pages", int2, (total_pages) => {
          return success(new Pagination(page, limit, total, total_pages));
        });
      });
    });
  });
}
function mod_action_decoder() {
  return then$(string3, (variant) => {
    if (variant === "muted") {
      return success(ModAction$Muted$const);
    } else if (variant === "banned") {
      return success(ModAction$Banned$const);
    } else {
      return failure(ModAction$Muted$const, "ModAction");
    }
  });
}
function auth_user_decoder() {
  return field("id", int2, (id2) => {
    return field("username", string3, (username) => {
      return field("email", string3, (email) => {
        return field("role_level", int2, (role_level) => {
          return field("mod_action", optional(mod_action_decoder()), (mod_action) => {
            return field("created_at", int2, (created_at) => {
              return success(new AuthUser(id2, username, email, role_level, mod_action, created_at));
            });
          });
        });
      });
    });
  });
}
function link_preview_decoder() {
  return field("url", string3, (url) => {
    return field("domain", string3, (domain) => {
      return field("site_name", optional(string3), (site_name) => {
        return field("title", optional(string3), (title) => {
          return field("description", optional(string3), (description) => {
            return field("image_url", optional(string3), (image_url) => {
              return field("favicon_url", optional(string3), (favicon_url) => {
                return success(new LinkPreview(url, domain, site_name, title, description, image_url, favicon_url));
              });
            });
          });
        });
      });
    });
  });
}
function user_search_result_decoder() {
  return field("id", int2, (id2) => {
    return field("username", string3, (username) => {
      return field("is_following", bool, (is_following) => {
        return success(new UserSearchResult(id2, username, is_following));
      });
    });
  });
}
function user_search_results_decoder() {
  return field("users", list2(user_search_result_decoder()), (users) => {
    return success(users);
  });
}
function user_post_decoder() {
  return field("id", int2, (id2) => {
    return field("created_at", int2, (created_at) => {
      return field("title", optional(string3), (title) => {
        return field("body", string3, (body) => {
          return field("link", optional(string3), (link) => {
            return field("image_url", optional(string3), (image_url) => {
              return field("preview", optional(link_preview_decoder()), (preview) => {
                return success(new UserPost(id2, created_at, title, body, link, image_url, preview));
              });
            });
          });
        });
      });
    });
  });
}
function user_profile_decoder() {
  return field("username", string3, (username) => {
    return field("id", int2, (id2) => {
      return field("followees", list2(int2), (followees) => {
        return field("created_at", int2, (created_at) => {
          return field("posts", list2(user_post_decoder()), (posts) => {
            return field("pagination", pagination_decoder(), (pagination) => {
              return success(new UserProfile(username, id2, followees, created_at, posts, pagination));
            });
          });
        });
      });
    });
  });
}
function followed_user_post_decoder() {
  return field("post_id", int2, (post_id) => {
    return field("title", optional(string3), (title) => {
      return field("body", string3, (body) => {
        return field("link", optional(string3), (link) => {
          return field("image_url", optional(string3), (image_url) => {
            return field("created_at", int2, (created_at) => {
              return field("username", string3, (username) => {
                return field("author_id", int2, (author_id) => {
                  return field("preview", optional(link_preview_decoder()), (preview) => {
                    return success(new FollowedUserPost(post_id, title, body, link, image_url, created_at, username, author_id, preview));
                  });
                });
              });
            });
          });
        });
      });
    });
  });
}
function paginated_posts_decoder() {
  return field("posts", list2(followed_user_post_decoder()), (posts) => {
    return field("pagination", pagination_decoder(), (pagination) => {
      return success(new PaginatedPosts(posts, pagination));
    });
  });
}
function decode_error_response() {
  return field("error", string3, (error) => {
    return success(error);
  });
}
function report_decoder() {
  return field("id", int2, (id2) => {
    return field("reporter", string3, (reporter) => {
      return field("reportee", string3, (reportee) => {
        return field("reason", string3, (reason) => {
          return field("status", string3, (status) => {
            return field("created_at", int2, (created_at) => {
              return success(new Report(id2, reporter, reportee, reason, status, created_at));
            });
          });
        });
      });
    });
  });
}
function format_day(ts) {
  let $ = to_calendar(ts, utc_offset);
  let date = $[0];
  let value2 = date.year;
  return month_to_string(date.month) + " " + to_string(date.day) + ", " + to_string(value2);
}
function drop_trailing_punct(loop$reversed) {
  while (true) {
    let reversed = loop$reversed;
    if (reversed instanceof Empty) {
      return reversed;
    } else {
      let first = reversed.head;
      let rest = reversed.tail;
      if (first === ".") {
        loop$reversed = rest;
      } else if (first === ",") {
        loop$reversed = rest;
      } else if (first === ";") {
        loop$reversed = rest;
      } else if (first === ":") {
        loop$reversed = rest;
      } else if (first === "!") {
        loop$reversed = rest;
      } else if (first === "?") {
        loop$reversed = rest;
      } else if (first === ")") {
        loop$reversed = rest;
      } else if (first === "]") {
        loop$reversed = rest;
      } else if (first === "}") {
        loop$reversed = rest;
      } else if (first === ">") {
        loop$reversed = rest;
      } else if (first === '"') {
        loop$reversed = rest;
      } else if (first === "'") {
        loop$reversed = rest;
      } else {
        return reversed;
      }
    }
  }
}
function trim_trailing_punctuation(token) {
  let graphemes2 = graphemes(token);
  let _block;
  let _pipe = graphemes2;
  let _pipe$1 = reverse(_pipe);
  let _pipe$2 = drop_trailing_punct(_pipe$1);
  _block = reverse(_pipe$2);
  let trimmed = _block;
  return concat2(trimmed);
}
function trim_leading_wrappers(loop$token) {
  while (true) {
    let token = loop$token;
    let $ = pop_grapheme(token);
    if ($ instanceof Ok2) {
      let first = $[0][0];
      let rest = $[0][1];
      if (first === "(") {
        loop$token = rest;
      } else if (first === "[") {
        loop$token = rest;
      } else if (first === "{") {
        loop$token = rest;
      } else if (first === "<") {
        loop$token = rest;
      } else if (first === '"') {
        loop$token = rest;
      } else if (first === "'") {
        loop$token = rest;
      } else {
        return token;
      }
    } else {
      return token;
    }
  }
}
function extract_first_url(text4) {
  let _pipe = text4;
  let _pipe$1 = replace(_pipe, `\r
`, " ");
  let _pipe$2 = replace(_pipe$1, `
`, " ");
  let _pipe$3 = replace(_pipe$2, "\r", " ");
  let _pipe$4 = replace(_pipe$3, "\t", " ");
  let _pipe$5 = split2(_pipe$4, " ");
  let _pipe$6 = find_map(_pipe$5, (token) => {
    let _block;
    let _pipe$62 = token;
    let _pipe$7 = trim_leading_wrappers(_pipe$62);
    _block = trim_trailing_punctuation(_pipe$7);
    let candidate = _block;
    let lowered = lowercase(candidate);
    let $ = starts_with(lowered, "http://") || starts_with(lowered, "https://");
    if ($) {
      let _block$1;
      let $1 = starts_with(lowered, "https://");
      if ($1) {
        _block$1 = drop_start(candidate, 8);
      } else {
        _block$1 = drop_start(candidate, 7);
      }
      let after_scheme = _block$1;
      let $2 = trim(after_scheme);
      if ($2 === "") {
        return new Error2(undefined);
      } else {
        return new Ok2(candidate);
      }
    } else {
      return new Error2(undefined);
    }
  });
  return from_result(_pipe$6);
}
// build/dev/javascript/client/client.ffi.mjs
function extract_selected_file(event3) {
  const file = event3?.target?.files?.[0];
  if (!file) {
    return new Error2(undefined);
  }
  const previewUrl = URL.createObjectURL(file);
  return new Ok2([file, file.name || "", file.type || "", file.size || 0, previewUrl]);
}
function revoke_object_url(url) {
  if (url) {
    URL.revokeObjectURL(url);
  }
}
function clear_file_input(id2) {
  const el = document.getElementById(id2);
  if (el) {
    el.value = "";
  }
}
async function post_form_data(title, body, file) {
  const formData = new FormData;
  if (title) {
    formData.append("title", title);
  }
  formData.append("body", body);
  if (file) {
    formData.append("image", file);
  }
  try {
    const res = await fetch("/v1/posts", {
      method: "POST",
      body: formData,
      credentials: "same-origin"
    });
    if (res.ok) {
      return new Ok2(undefined);
    }
    let message2 = "failed creating post";
    try {
      const data2 = await res.json();
      if (data2 && typeof data2.error === "string") {
        message2 = data2.error;
      }
    } catch (_) {}
    return new Error2(message2);
  } catch (_) {
    return new Error2("network error");
  }
}
function submit_post_with_image(title, body, file) {
  return post_form_data(title, body, file);
}
function submit_post_without_image(title, body) {
  return post_form_data(title, body, null);
}
function update_page_query(page) {
  try {
    const url = new URL(window.location.href);
    if (page <= 1) {
      url.searchParams.delete("page");
    } else {
      url.searchParams.set("page", String(page));
    }
    window.history.replaceState(null, "", url.toString());
  } catch (_) {}
}
function scroll_to_top() {
  try {
    window.scrollTo({ top: 0, behavior: "smooth" });
  } catch (_) {}
}
function delay(ms, callback) {
  setTimeout(callback, ms);
}
// build/dev/javascript/formal/formal/form.mjs
class Form extends CustomType {
  constructor(translator, values3, errors, run2) {
    super();
    this.translator = translator;
    this.values = values3;
    this.errors = errors;
    this.run = run2;
  }
}

class Schema extends CustomType {
  constructor(run2) {
    super();
    this.run = run2;
  }
}

class MustBePresent extends CustomType {
}
var FieldError$MustBePresent$const = new MustBePresent;
class MustBeInt extends CustomType {
}
var FieldError$MustBeInt$const = new MustBeInt;
class MustBeFloat extends CustomType {
}
var FieldError$MustBeFloat$const = new MustBeFloat;
class MustBeEmail extends CustomType {
}
var FieldError$MustBeEmail$const = new MustBeEmail;
class MustBePhoneNumber extends CustomType {
}
var FieldError$MustBePhoneNumber$const = new MustBePhoneNumber;
class MustBeUrl extends CustomType {
}
var FieldError$MustBeUrl$const = new MustBeUrl;
class MustBeDate extends CustomType {
}
var FieldError$MustBeDate$const = new MustBeDate;
class MustBeTime extends CustomType {
}
var FieldError$MustBeTime$const = new MustBeTime;
class MustBeDateTime extends CustomType {
}
var FieldError$MustBeDateTime$const = new MustBeDateTime;
class MustBeColour extends CustomType {
}
var FieldError$MustBeColour$const = new MustBeColour;
class MustBeStringLengthMoreThan extends CustomType {
  constructor(limit) {
    super();
    this.limit = limit;
  }
}
class MustBeStringLengthLessThan extends CustomType {
  constructor(limit) {
    super();
    this.limit = limit;
  }
}
class MustBeIntMoreThan extends CustomType {
  constructor(limit) {
    super();
    this.limit = limit;
  }
}
class MustBeIntLessThan extends CustomType {
  constructor(limit) {
    super();
    this.limit = limit;
  }
}
class MustBeFloatMoreThan extends CustomType {
  constructor(limit) {
    super();
    this.limit = limit;
  }
}
class MustBeFloatLessThan extends CustomType {
  constructor(limit) {
    super();
    this.limit = limit;
  }
}
class MustBeAccepted extends CustomType {
}
var FieldError$MustBeAccepted$const = new MustBeAccepted;
class MustConfirm extends CustomType {
}
var FieldError$MustConfirm$const = new MustConfirm;
class MustBeUnique extends CustomType {
}
var FieldError$MustBeUnique$const = new MustBeUnique;
class Parser extends CustomType {
  constructor(run2) {
    super();
    this.run = run2;
  }
}

class Check extends CustomType {
}
var CheckingStatus$Check$const = new Check;

class DontCheck extends CustomType {
}
var CheckingStatus$DontCheck$const = new DontCheck;
var parse_string = /* @__PURE__ */ new Parser(string_parser);
var parse_email = /* @__PURE__ */ new Parser(email_parser);
function en_gb(error) {
  if (error instanceof MustBePresent) {
    return "must not be blank";
  } else if (error instanceof MustBeInt) {
    return "must be a whole number";
  } else if (error instanceof MustBeFloat) {
    return "must be a number";
  } else if (error instanceof MustBeEmail) {
    return "must be an email";
  } else if (error instanceof MustBePhoneNumber) {
    return "must be a phone number";
  } else if (error instanceof MustBeUrl) {
    return "must be a URL";
  } else if (error instanceof MustBeDate) {
    return "must be a date";
  } else if (error instanceof MustBeTime) {
    return "must be a time";
  } else if (error instanceof MustBeDateTime) {
    return "must be a date and time";
  } else if (error instanceof MustBeColour) {
    return "must be a hex colour code";
  } else if (error instanceof MustBeStringLengthMoreThan) {
    let limit = error.limit;
    return "must be more than " + to_string(limit) + " characters";
  } else if (error instanceof MustBeStringLengthLessThan) {
    let limit = error.limit;
    return "must be less than " + to_string(limit) + " characters";
  } else if (error instanceof MustBeIntMoreThan) {
    let limit = error.limit;
    return "must be more than " + to_string(limit);
  } else if (error instanceof MustBeIntLessThan) {
    let limit = error.limit;
    return "must be less than " + to_string(limit);
  } else if (error instanceof MustBeFloatMoreThan) {
    let limit = error.limit;
    return "must be more than " + float_to_string(limit);
  } else if (error instanceof MustBeFloatLessThan) {
    let limit = error.limit;
    return "must be less than " + float_to_string(limit);
  } else if (error instanceof MustBeAccepted) {
    return "must be accepted";
  } else if (error instanceof MustConfirm) {
    return "doesn't match";
  } else if (error instanceof MustBeUnique) {
    return "is already in use";
  } else {
    let message2 = error.message;
    return message2;
  }
}
function new$6(schema) {
  return new Form(en_gb, List$Empty$const, List$Empty$const, schema.run);
}
function field_value(form2, name2) {
  let _pipe = form2.values;
  let _pipe$1 = key_find(_pipe, name2);
  return unwrap2(_pipe$1, "");
}
function run2(form2) {
  let $ = form2.run(form2.values, List$Empty$const);
  let value2 = $[0];
  let errors = $[1];
  if (errors instanceof Empty) {
    return new Ok2(value2);
  } else {
    return new Error2(new Form(form2.translator, form2.values, errors, form2.run));
  }
}
function field2(name2, parser, continuation) {
  return new Schema((values3, errors) => {
    let input2 = key_filter(values3, name2);
    let $ = parser.run(input2, CheckingStatus$Check$const);
    let value2 = $[0];
    let new_errors = $[2];
    let _block;
    if (new_errors instanceof Empty) {
      _block = errors;
    } else {
      _block = prepend([name2, new_errors], errors);
    }
    let errors$1 = _block;
    return continuation(value2).run(values3, errors$1);
  });
}
function success2(value2) {
  return new Schema((_, errors) => {
    return [value2, errors];
  });
}
function add_values(form2, values3) {
  return new Form(form2.translator, append2(values3, form2.values), form2.errors, form2.run);
}
function string_parser(inputs, status) {
  if (inputs instanceof Empty) {
    return ["", status, List$Empty$const];
  } else {
    let input2 = inputs.head;
    return [input2, status, List$Empty$const];
  }
}
function value_parser(inputs, zero, status, error, next) {
  if (inputs instanceof Empty) {
    return [
      zero,
      CheckingStatus$DontCheck$const,
      prepend(error, List$Empty$const)
    ];
  } else {
    let input2 = inputs.head;
    let $ = next(input2);
    if ($ instanceof Ok2) {
      let t = $[0];
      return [t, status, List$Empty$const];
    } else {
      return [
        zero,
        CheckingStatus$DontCheck$const,
        prepend(error, List$Empty$const)
      ];
    }
  }
}
function email_parser(inputs, status) {
  return value_parser(inputs, "", status, FieldError$MustBeEmail$const, (input2) => {
    let $ = contains_string(input2, "@");
    if ($) {
      return new Ok2(input2);
    } else {
      return new Error2(undefined);
    }
  });
}
function add_check(parser, checker) {
  return new Parser((inputs, status) => {
    let $ = parser.run(inputs, status);
    let value2 = $[0];
    let status$1 = $[1];
    let errors = $[2];
    let _block;
    if (status$1 instanceof Check) {
      let $1 = checker(value2);
      if ($1 instanceof Ok2) {
        _block = errors;
      } else {
        let error = $1[0];
        _block = prepend(error, errors);
      }
    } else {
      _block = errors;
    }
    let errors$1 = _block;
    return [value2, status$1, errors$1];
  });
}
function check_not_empty(parser) {
  return add_check(parser, (x) => {
    if (x === "") {
      return new Error2(FieldError$MustBePresent$const);
    } else {
      return new Ok2(x);
    }
  });
}
function check_string_length_more_than(parser, limit) {
  return add_check(parser, (x) => {
    let $ = string_length(x) > limit;
    if ($) {
      return new Ok2(x);
    } else {
      return new Error2(new MustBeStringLengthMoreThan(limit));
    }
  });
}
function check_string_length_less_than(parser, limit) {
  return add_check(parser, (x) => {
    let $ = string_length(x) < limit;
    if ($) {
      return new Ok2(x);
    } else {
      return new Error2(new MustBeStringLengthLessThan(limit));
    }
  });
}
function field_error_messages(form2, name2) {
  let _pipe = form2.errors;
  let _pipe$1 = key_filter(_pipe, name2);
  return flat_map(_pipe$1, (_capture) => {
    return map2(_capture, form2.translator);
  });
}

// build/dev/javascript/lustre/lustre/event.mjs
function on(name2, handler) {
  return event(name2, map3(handler, (message2) => {
    return new Handler(false, false, message2);
  }), empty_list, never, never, 0, 0);
}
function prevent_default(event4) {
  if (event4 instanceof Event2) {
    return new Event2(event4.kind, event4.name, event4.handler, event4.include, always, event4.stop_propagation, event4.debounce, event4.throttle);
  } else {
    return event4;
  }
}
function on_click(message2) {
  return on("click", success(message2));
}
function on_input(message2) {
  return on("input", subfield(prepend("target", prepend("value", List$Empty$const)), string3, (value2) => {
    return success(message2(value2));
  }));
}
function formdata_decoder() {
  let string_value_decoder = field(0, string3, (key) => {
    return field(1, one_of(map3(string3, (var0) => {
      return new Ok2(var0);
    }), prepend(success(error_nil), List$Empty$const)), (value2) => {
      let _pipe2 = value2;
      let _pipe$12 = map4(_pipe2, (_capture) => {
        return new$5(key, _capture);
      });
      return success(_pipe$12);
    });
  });
  let _pipe = string_value_decoder;
  let _pipe$1 = list2(_pipe);
  return map3(_pipe$1, values2);
}
function on_submit(message2) {
  let _pipe = on("submit", subfield(prepend("detail", prepend("formData", List$Empty$const)), formdata_decoder(), (formdata) => {
    let _pipe2 = formdata;
    let _pipe$1 = message2(_pipe2);
    return success(_pipe$1);
  }));
  return prevent_default(_pipe);
}
function on_focus(message2) {
  return on("focus", success(message2));
}
function on_blur(message2) {
  return on("blur", success(message2));
}

// build/dev/javascript/lustre/lustre/element/svg.mjs
var namespace = "http://www.w3.org/2000/svg";
function circle(attrs) {
  return namespaced(namespace, "circle", attrs, empty_list);
}
function rect(attrs) {
  return namespaced(namespace, "rect", attrs, empty_list);
}
function svg2(attrs, children) {
  return namespaced(namespace, "svg", attrs, children);
}
function path(attrs) {
  return namespaced(namespace, "path", attrs, empty_list);
}

// build/dev/javascript/client/client/icon.mjs
function users() {
  return svg(prepend(attribute2("stroke-linejoin", "round"), prepend(attribute2("stroke-linecap", "round"), prepend(attribute2("stroke-width", "2"), prepend(attribute2("stroke", "currentColor"), prepend(attribute2("fill", "none"), prepend(attribute2("viewBox", "0 0 24 24"), prepend(attribute2("height", "24"), prepend(attribute2("width", "24"), prepend(attribute2("xmlns", "http://www.w3.org/2000/svg"), List$Empty$const))))))))), prepend(path(prepend(attribute2("d", "M16 21v-2a4 4 0 0 0-4-4H6a4 4 0 0 0-4 4v2"), List$Empty$const)), prepend(path(prepend(attribute2("d", "M16 3.128a4 4 0 0 1 0 7.744"), List$Empty$const)), prepend(path(prepend(attribute2("d", "M22 21v-2a4 4 0 0 0-3-3.87"), List$Empty$const)), prepend(circle(prepend(attribute2("r", "4"), prepend(attribute2("cy", "7"), prepend(attribute2("cx", "9"), List$Empty$const)))), List$Empty$const)))));
}
function plus() {
  return svg2(prepend(attribute2("stroke-linejoin", "round"), prepend(attribute2("stroke-linecap", "round"), prepend(attribute2("stroke-width", "2"), prepend(attribute2("stroke", "currentColor"), prepend(attribute2("fill", "none"), prepend(attribute2("viewBox", "0 0 24 24"), prepend(attribute2("height", "20"), prepend(attribute2("width", "20"), prepend(attribute2("xmlns", "http://www.w3.org/2000/svg"), List$Empty$const))))))))), prepend(path(prepend(attribute2("d", "M5 12h14"), List$Empty$const)), prepend(path(prepend(attribute2("d", "M12 5v14"), List$Empty$const)), List$Empty$const)));
}
function square_user_round() {
  return svg2(prepend(class$("lucide lucide-square-user-round-icon lucide-square-user-round"), prepend(attribute2("stroke-linejoin", "round"), prepend(attribute2("stroke-linecap", "round"), prepend(attribute2("stroke-width", "2"), prepend(attribute2("stroke", "currentColor"), prepend(attribute2("fill", "none"), prepend(attribute2("viewBox", "0 0 24 24"), prepend(attribute2("height", "24"), prepend(attribute2("width", "24"), prepend(attribute2("xmlns", "http://www.w3.org/2000/svg"), List$Empty$const)))))))))), prepend(path(prepend(attribute2("d", "M18 21a6 6 0 0 0-12 0"), List$Empty$const)), prepend(circle(prepend(attribute2("r", "4"), prepend(attribute2("cy", "11"), prepend(attribute2("cx", "12"), List$Empty$const)))), prepend(rect(prepend(attribute2("rx", "2"), prepend(attribute2("y", "3"), prepend(attribute2("x", "3"), prepend(attribute2("height", "18"), prepend(attribute2("width", "18"), List$Empty$const)))))), List$Empty$const))));
}
function repeat2(class$2) {
  return svg2(toList([
    class$("lucide lucide-repeat2-icon lucide-repeat-2"),
    class$2,
    attribute2("stroke-linejoin", "round"),
    attribute2("stroke-linecap", "round"),
    attribute2("stroke-width", "2"),
    attribute2("stroke", "currentColor"),
    attribute2("fill", "none"),
    attribute2("viewBox", "0 0 24 24"),
    attribute2("height", "24"),
    attribute2("width", "24"),
    attribute2("xmlns", "http://www.w3.org/2000/svg")
  ]), prepend(path(prepend(attribute2("d", "m2 9 3-3 3 3"), List$Empty$const)), prepend(path(prepend(attribute2("d", "M13 18H7a2 2 0 0 1-2-2V6"), List$Empty$const)), prepend(path(prepend(attribute2("d", "m22 15-3 3-3-3"), List$Empty$const)), prepend(path(prepend(attribute2("d", "M11 6h6a2 2 0 0 1 2 2v10"), List$Empty$const)), List$Empty$const)))));
}
function share(attrs) {
  return svg2(append2(prepend(class$("lucide lucide-share-icon lucide-share"), prepend(attribute2("stroke-linejoin", "round"), prepend(attribute2("stroke-linecap", "round"), prepend(attribute2("stroke-width", "2"), prepend(attribute2("stroke", "currentColor"), prepend(attribute2("fill", "none"), prepend(attribute2("viewBox", "0 0 24 24"), prepend(attribute2("height", "20"), prepend(attribute2("width", "20"), prepend(attribute2("xmlns", "http://www.w3.org/2000/svg"), List$Empty$const)))))))))), attrs), prepend(path(prepend(attribute2("d", "M12 2v13"), List$Empty$const)), prepend(path(prepend(attribute2("d", "m16 6-4-4-4 4"), List$Empty$const)), prepend(path(prepend(attribute2("d", "M4 12v8a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2v-8"), List$Empty$const)), List$Empty$const))));
}
function circle_check(attrs) {
  return svg2(append2(prepend(class$("lucide lucide-circle-check-big-icon lucide-circle-check-big"), prepend(attribute2("stroke-linejoin", "round"), prepend(attribute2("stroke-linecap", "round"), prepend(attribute2("stroke-width", "2"), prepend(attribute2("stroke", "currentColor"), prepend(attribute2("fill", "none"), prepend(attribute2("viewBox", "0 0 24 24"), prepend(attribute2("height", "24"), prepend(attribute2("width", "24"), prepend(attribute2("xmlns", "http://www.w3.org/2000/svg"), List$Empty$const)))))))))), attrs), prepend(path(prepend(attribute2("d", "M21.801 10A10 10 0 1 1 17 3.335"), List$Empty$const)), prepend(path(prepend(attribute2("d", "m9 11 3 3L22 4"), List$Empty$const)), List$Empty$const)));
}
function flag(attrs) {
  return svg2(append2(prepend(class$("lucide lucide-flag-icon lucide-flag"), prepend(attribute2("stroke-linejoin", "round"), prepend(attribute2("stroke-linecap", "round"), prepend(attribute2("stroke-width", "2"), prepend(attribute2("stroke", "currentColor"), prepend(attribute2("fill", "none"), prepend(attribute2("viewBox", "0 0 24 24"), prepend(attribute2("height", "20"), prepend(attribute2("width", "20"), prepend(attribute2("xmlns", "http://www.w3.org/2000/svg"), List$Empty$const)))))))))), attrs), prepend(path(prepend(attribute2("d", "M4 22V4a1 1 0 0 1 .4-.8A6 6 0 0 1 8 2c3 0 5 2 7.333 2q2 0 3.067-.8A1 1 0 0 1 20 4v10a1 1 0 0 1-.4.8A6 6 0 0 1 16 16c-3 0-5-2-8-2a6 6 0 0 0-4 1.528"), List$Empty$const)), List$Empty$const));
}
function trash_2(attrs) {
  return svg2(append2(prepend(class$("lucide lucide-trash2-icon lucide-trash-2"), prepend(attribute2("stroke-linejoin", "round"), prepend(attribute2("stroke-linecap", "round"), prepend(attribute2("stroke-width", "2"), prepend(attribute2("stroke", "currentColor"), prepend(attribute2("fill", "none"), prepend(attribute2("viewBox", "0 0 24 24"), prepend(attribute2("height", "20"), prepend(attribute2("width", "20"), prepend(attribute2("xmlns", "http://www.w3.org/2000/svg"), List$Empty$const)))))))))), attrs), prepend(path(prepend(attribute2("d", "M10 11v6"), List$Empty$const)), prepend(path(prepend(attribute2("d", "M14 11v6"), List$Empty$const)), prepend(path(prepend(attribute2("d", "M19 6v14a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2V6"), List$Empty$const)), prepend(path(prepend(attribute2("d", "M3 6h18"), List$Empty$const)), prepend(path(prepend(attribute2("d", "M8 6V4a2 2 0 0 1 2-2h4a2 2 0 0 1 2 2v2"), List$Empty$const)), List$Empty$const))))));
}
function loader_circle(attrs) {
  return svg2(append2(prepend(class$("lucide lucide-loader-circle-icon lucide-loader-circle"), prepend(attribute2("stroke-linejoin", "round"), prepend(attribute2("stroke-linecap", "round"), prepend(attribute2("stroke-width", "2"), prepend(attribute2("stroke", "currentColor"), prepend(attribute2("fill", "none"), prepend(attribute2("viewBox", "0 0 24 24"), prepend(attribute2("height", "20"), prepend(attribute2("width", "20"), prepend(attribute2("xmlns", "http://www.w3.org/2000/svg"), List$Empty$const)))))))))), attrs), prepend(path(prepend(attribute2("d", "M21 12a9 9 0 1 1-6.219-8.56"), List$Empty$const)), List$Empty$const));
}
function search(attrs) {
  return svg2(append2(prepend(class$("lucide lucide-search-icon lucide-search"), prepend(attribute2("stroke-linejoin", "round"), prepend(attribute2("stroke-linecap", "round"), prepend(attribute2("stroke-width", "2"), prepend(attribute2("stroke", "currentColor"), prepend(attribute2("fill", "none"), prepend(attribute2("viewBox", "0 0 24 24"), prepend(attribute2("height", "18"), prepend(attribute2("width", "18"), prepend(attribute2("xmlns", "http://www.w3.org/2000/svg"), List$Empty$const)))))))))), attrs), prepend(path(prepend(attribute2("d", "m21 21-4.34-4.34"), List$Empty$const)), prepend(circle(prepend(attribute2("cx", "11"), prepend(attribute2("cy", "11"), prepend(attribute2("r", "8"), List$Empty$const)))), List$Empty$const)));
}
function x(attrs) {
  return svg2(append2(prepend(class$("lucide lucide-x-icon lucide-x"), prepend(attribute2("stroke-linejoin", "round"), prepend(attribute2("stroke-linecap", "round"), prepend(attribute2("stroke-width", "2"), prepend(attribute2("stroke", "currentColor"), prepend(attribute2("fill", "none"), prepend(attribute2("viewBox", "0 0 24 24"), prepend(attribute2("height", "16"), prepend(attribute2("width", "16"), prepend(attribute2("xmlns", "http://www.w3.org/2000/svg"), List$Empty$const)))))))))), attrs), prepend(path(prepend(attribute2("d", "M18 6 6 18"), List$Empty$const)), prepend(path(prepend(attribute2("d", "m6 6 12 12"), List$Empty$const)), List$Empty$const)));
}

// build/dev/javascript/plinth/location_ffi.mjs
function href2(location) {
  return location.href;
}

// build/dev/javascript/plinth/plinth/browser/element.mjs
class BeforeBegin extends CustomType {
}
var Position$BeforeBegin$const = new BeforeBegin;
class AfterBegin extends CustomType {
}
var Position$AfterBegin$const = new AfterBegin;
class BeforeEnd extends CustomType {
}
var Position$BeforeEnd$const = new BeforeEnd;
class AfterEnd extends CustomType {
}
var Position$AfterEnd$const = new AfterEnd;

// build/dev/javascript/plinth/window_ffi.mjs
function crypto(self) {
  const crypto2 = self.crypto;
  if (crypto2 && crypto2 instanceof globalThis.Crypto) {
    return Result$Ok(crypto2);
  }
  return Result$Error();
}
function self() {
  return globalThis;
}
function alert(message2) {
  window.alert(message2);
}
function confirm(message2) {
  return window.confirm(message2);
}
function prompt(message2, defaultValue) {
  let text4 = window.prompt(message2, defaultValue);
  if (text4 !== null) {
    return Result$Ok(text4);
  } else {
    return Result$Error();
  }
}
function addEventListener4(type, listener) {
  return window.addEventListener(type, listener);
}
function document2(window2) {
  return window2.document;
}
async function requestWakeLock() {
  try {
    return Result$Ok(await window.navigator.wakeLock.request("screen"));
  } catch (error) {
    return Result$Error(error.toString());
  }
}
function location(window2) {
  return window2.location;
}
function focus2(w) {
  return w.focus();
}
function innerHeight(w) {
  return w.innerHeight;
}
function innerWidth(w) {
  return w.innerWidth;
}
function outerHeight(w) {
  return w.outerHeight;
}
function outerWidth(w) {
  return w.outerWidth;
}
function screenX(w) {
  return w.screenX;
}
function screenY(w) {
  return w.screenY;
}
function screenTop(w) {
  return w.screenTop;
}
function screenLeft(w) {
  return w.screenLeft;
}
function scrollX(w) {
  return w.scrollX;
}
function scrollY(w) {
  return w.scrollY;
}
function opener(window2) {
  const opener2 = window2.opener;
  if (opener2) {
    return Result$Ok(opener2);
  } else {
    return Result$Error();
  }
}
function postMessage(window2, message2, targetOrigin) {
  window2.postMessage(message2, targetOrigin);
}
function onMessage(worker2, callback) {
  worker2.addEventListener("message", function(message2) {
    callback(message2);
  });
}
function open(url, target3, features) {
  try {
    return Result$Ok(window.open(url, target3, features));
  } catch (error) {
    return Result$Error(error.toString());
  }
}
function close(w) {
  w.close();
}
function closed(w) {
  return w.closed;
}
function queueMicrotask2(callback) {
  return window.queueMicrotask(callback);
}
function requestAnimationFrame(callback) {
  return window.requestAnimationFrame(callback);
}
function cancelAnimationFrame(callback) {
  return window.cancelAnimationFrame(callback);
}
function eval_(string) {
  try {
    return Result$Ok(eval(string));
  } catch (error) {
    return Result$Error(error.toString());
  }
}
async function import_(string6) {
  try {
    return Result$Ok(await import(string6));
  } catch (error) {
    return Result$Error(error.toString());
  }
}

// build/dev/javascript/client/client/route.mjs
class Home extends CustomType {
}
var Route$Home$const = new Home;
class CreatePost extends CustomType {
}
var Route$CreatePost$const = new CreatePost;
class Login extends CustomType {
}
var Route$Login$const = new Login;
class Register extends CustomType {
}
var Route$Register$const = new Register;
class Logout extends CustomType {
}
var Route$Logout$const = new Logout;
class NotFound extends CustomType {
}
var Route$NotFound$const = new NotFound;
class User extends CustomType {
  constructor(username) {
    super();
    this.username = username;
  }
}
class Activate extends CustomType {
  constructor(token) {
    super();
    this.token = token;
  }
}
class Following extends CustomType {
}
var Route$Following$const = new Following;
class Profile extends CustomType {
}
var Route$Profile$const = new Profile;
class Report2 extends CustomType {
}
var Route$Report$const = new Report2;
function get_route() {
  let _block;
  let $ = (() => {
    let _pipe = self();
    let _pipe$1 = location(_pipe);
    let _pipe$2 = href2(_pipe$1);
    return parse3(_pipe$2);
  })();
  if ($ instanceof Ok2) {
    let uri2 = $[0];
    _block = uri2;
  } else {
    _block = empty;
  }
  let uri = _block;
  let _block$1;
  let $1 = parse_query((() => {
    let $22 = uri.query;
    if ($22 instanceof Some) {
      let query_string = $22[0];
      return query_string;
    } else {
      return "";
    }
  })());
  if ($1 instanceof Ok2) {
    let queries = $1[0];
    let $22 = find(queries, (query) => {
      return query[0] === "token";
    });
    if ($22 instanceof Ok2) {
      let query = $22[0];
      _block$1 = new Some(query[1]);
    } else {
      _block$1 = Option$None$const;
    }
  } else {
    _block$1 = Option$None$const;
  }
  let token = _block$1;
  let $2 = (() => {
    let _pipe = uri.path;
    return path_segments(_pipe);
  })();
  if ($2 instanceof Empty) {
    return Route$Home$const;
  } else {
    let $3 = $2.tail;
    if ($3 instanceof Empty) {
      let $4 = $2.head;
      if ($4 === "profile") {
        return Route$Profile$const;
      } else if ($4 === "login") {
        return Route$Login$const;
      } else if ($4 === "register") {
        return Route$Register$const;
      } else if ($4 === "activate") {
        return new Activate(token);
      } else if ($4 === "following") {
        return Route$Following$const;
      } else if ($4 === "reports") {
        return Route$Report$const;
      } else {
        return Route$NotFound$const;
      }
    } else if ($3.tail instanceof Empty) {
      let $4 = $2.head;
      if ($4 === "posts" && $3.head === "create") {
        return Route$CreatePost$const;
      } else if ($4 === "users") {
        let username = $3.head;
        return new User(username);
      } else {
        return Route$NotFound$const;
      }
    } else {
      return Route$NotFound$const;
    }
  }
}
function get_page() {
  let _block;
  let $ = (() => {
    let _pipe = self();
    let _pipe$1 = location(_pipe);
    let _pipe$2 = href2(_pipe$1);
    return parse3(_pipe$2);
  })();
  if ($ instanceof Ok2) {
    let uri2 = $[0];
    _block = uri2;
  } else {
    _block = empty;
  }
  let uri = _block;
  let $1 = parse_query((() => {
    let $2 = uri.query;
    if ($2 instanceof Some) {
      let query_string = $2[0];
      return query_string;
    } else {
      return "";
    }
  })());
  if ($1 instanceof Ok2) {
    let queries = $1[0];
    let $2 = find(queries, (query) => {
      return query[0] === "page";
    });
    if ($2 instanceof Ok2) {
      let value3 = $2[0][1];
      let $3 = parse_int(value3);
      if ($3 instanceof Ok2) {
        let page = $3[0];
        if (page >= 1) {
          return page;
        } else {
          return 1;
        }
      } else {
        return 1;
      }
    } else {
      return 1;
    }
  } else {
    return 1;
  }
}

// build/dev/javascript/client/client/style.mjs
function dripple_button() {
  return class$("bg-dripple-accent border-2 border-dripple-link " + "shadow-[4px_4px_0_var(--color-dripple-link)] transition-all duration-100 " + "hover:bg-dripple-accent-hover hover:translate-x-1 hover:translate-y-1 " + "hover:shadow-none px-4 py-2 rounded-md text-dripple-base font-semibold " + "cursor-pointer disabled:opacity-50 disabled:cursor-not-allowed " + "disabled:hover:translate-x-0 disabled:hover:translate-y-0 mt-2");
}
function dripple_button_secondary() {
  return class$("bg-dripple-surface border-2 border-dripple-border " + "hover:border-dripple-accent hover:bg-dripple-surface-hover " + "transition-colors duration-150 px-4 py-2 rounded-md " + "text-dripple-text font-semibold cursor-pointer mt-2");
}
function dripple_input() {
  return "bg-dripple-surface border border-dripple-border rounded-md block w-full " + "px-3 py-2 text-dripple-text placeholder:text-dripple-muted " + "focus:outline-none focus:border-dripple-accent focus:ring-1 " + "focus:ring-dripple-accent transition-colors";
}

// build/dev/javascript/client/client/component.mjs
var FILEPATH = "src/client/component.gleam";

class UserClickedShareButton extends CustomType {
  constructor(post_id, text4) {
    super();
    this.post_id = post_id;
    this.text = text4;
  }
}
class UserClickedRepostButton extends CustomType {
  constructor(post2) {
    super();
    this.post = post2;
  }
}
class UserClickedReportButton extends CustomType {
  constructor(username) {
    super();
    this.username = username;
  }
}
class UserClickedDeletePostButton extends CustomType {
  constructor(id2) {
    super();
    this.id = id2;
  }
}
class UserSearchModel extends CustomType {
  constructor(query, results, loading, open2, pending_usernames, request_id) {
    super();
    this.query = query;
    this.results = results;
    this.loading = loading;
    this.open = open2;
    this.pending_usernames = pending_usernames;
    this.request_id = request_id;
  }
}
class UserTypedSearch extends CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
class UserFocusedSearch extends CustomType {
}
var UserSearchMessage$UserFocusedSearch$const = new UserFocusedSearch;
class UserClosedSearch extends CustomType {
}
var UserSearchMessage$UserClosedSearch$const = new UserClosedSearch;
class UserClearedSearch extends CustomType {
}
var UserSearchMessage$UserClearedSearch$const = new UserClearedSearch;
class UserClickedSearchFollow extends CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
class UserClickedSearchUnfollow extends CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
class UserClickedLogin extends CustomType {
}
var NavbarMessage$UserClickedLogin$const = new UserClickedLogin;
class UserClickedRegister extends CustomType {
}
var NavbarMessage$UserClickedRegister$const = new UserClickedRegister;
class UserClickedCreatePost extends CustomType {
}
var NavbarMessage$UserClickedCreatePost$const = new UserClickedCreatePost;
class UserClickedLogout extends CustomType {
}
var NavbarMessage$UserClickedLogout$const = new UserClickedLogout;
class SearchMessage extends CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
class UserClickedCancel extends CustomType {
}
var ReportMessage$UserClickedCancel$const = new UserClickedCancel;
class UserSubmittedReportForm extends CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
class PostActionModel extends CustomType {
  constructor(reposted_posts, shared_posts, reported_users, deleting_posts) {
    super();
    this.reposted_posts = reposted_posts;
    this.shared_posts = shared_posts;
    this.reported_users = reported_users;
    this.deleting_posts = deleting_posts;
  }
}
class DisplayPost extends CustomType {
  constructor(id2, title2, body2, link, image_url, preview, created_at, author, author_id) {
    super();
    this.id = id2;
    this.title = title2;
    this.body = body2;
    this.link = link;
    this.image_url = image_url;
    this.preview = preview;
    this.created_at = created_at;
    this.author = author;
    this.author_id = author_id;
  }
}
class CreateReport extends CustomType {
  constructor(reportee, reason) {
    super();
    this.reportee = reportee;
    this.reason = reason;
  }
}
class PageNumber extends CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
class Ellipsis extends CustomType {
}
var PageItem$Ellipsis$const = new Ellipsis;
function empty_user_search() {
  return new UserSearchModel("", List$Empty$const, false, false, List$Empty$const, 0);
}
function search_result_row(user, is_pending, compact) {
  let _block;
  if (compact) {
    _block = "px-3.5 py-2.5";
  } else {
    _block = "px-4 py-3";
  }
  let row_padding = _block;
  let _block$1;
  if (compact) {
    _block$1 = "text-sm font-medium hover:text-dripple-link transition-colors truncate";
  } else {
    _block$1 = "text-base font-medium hover:text-dripple-link transition-colors truncate";
  }
  let name_class = _block$1;
  let _block$2;
  let $ = user.is_following;
  if ($) {
    _block$2 = "shrink-0 px-3 py-1 rounded-md text-xs font-semibold bg-dripple-surface " + "border border-dripple-border text-dripple-text hover:border-dripple-accent " + "hover:text-dripple-accent transition-colors cursor-pointer " + "disabled:opacity-50 disabled:cursor-not-allowed";
  } else {
    _block$2 = "shrink-0 px-3 py-1 rounded-md text-xs font-semibold bg-dripple-accent " + "text-dripple-base border border-dripple-link hover:bg-dripple-accent-hover " + "transition-colors cursor-pointer disabled:opacity-50 disabled:cursor-not-allowed";
  }
  let follow_button_class = _block$2;
  return li(prepend(class$("flex items-center justify-between gap-3 " + row_padding), List$Empty$const), prepend(a(prepend(href("/users/" + user.username), prepend(class$(name_class), List$Empty$const)), prepend(text3("@" + user.username), List$Empty$const)), prepend(button(prepend(type_("button"), prepend(disabled(is_pending), prepend(class$(follow_button_class), prepend(on_click((() => {
    let $1 = user.is_following;
    if ($1) {
      return new UserClickedSearchUnfollow(user.username);
    } else {
      return new UserClickedSearchFollow(user.username);
    }
  })()), List$Empty$const)))), prepend(text3((() => {
    let $1 = user.is_following;
    if ($1) {
      if (is_pending) {
        return "Unfollowing...";
      } else {
        return "Unfollow";
      }
    } else if (is_pending) {
      return "Following...";
    } else {
      return "Follow";
    }
  })()), List$Empty$const)), List$Empty$const)));
}
function on_escape_close() {
  return on("keydown", field("key", string3, (key2) => {
    if (key2 === "Escape") {
      return success(UserSearchMessage$UserClosedSearch$const);
    } else {
      return failure(UserSearchMessage$UserClosedSearch$const, "Escape");
    }
  }));
}
function navbar_user_search(model) {
  let has_query = trim(model.query) !== "";
  let show_dropdown = model.open && has_query;
  return fragment2(prepend((() => {
    if (show_dropdown) {
      return div(prepend(on_click(UserSearchMessage$UserClosedSearch$const), prepend(class$("fixed inset-0 z-40"), List$Empty$const)), List$Empty$const);
    } else {
      return none3();
    }
  })(), prepend(div(prepend(class$("relative flex-1 max-w-sm z-50"), List$Empty$const), prepend(div(prepend(class$("relative flex items-center"), List$Empty$const), prepend(span(prepend(class$("pointer-events-none absolute left-3 text-dripple-muted flex items-center"), List$Empty$const), prepend(search(List$Empty$const), List$Empty$const)), prepend(input(prepend(type_("text"), prepend(value(model.query), prepend(placeholder("Search users..."), prepend(attribute2("aria-label", "Search users"), prepend(attribute2("autocomplete", "off"), prepend(on_input((var0) => {
    return new UserTypedSearch(var0);
  }), prepend(on_focus(UserSearchMessage$UserFocusedSearch$const), prepend(on_escape_close(), prepend(class$("w-full rounded-full bg-dripple-base border border-dripple-border " + "pl-9 pr-8 py-1.5 text-sm text-dripple-text placeholder:text-dripple-muted " + "focus:outline-none focus:border-dripple-accent focus:ring-1 " + "focus:ring-dripple-accent transition-colors"), List$Empty$const)))))))))), prepend((() => {
    let $ = model.query !== "";
    if ($) {
      return button(prepend(type_("button"), prepend(attribute2("aria-label", "Clear search"), prepend(on_click(UserSearchMessage$UserClearedSearch$const), prepend(class$("absolute right-2.5 text-dripple-muted hover:text-dripple-text " + "transition-colors cursor-pointer flex items-center"), List$Empty$const)))), prepend(x(List$Empty$const), List$Empty$const));
    } else {
      return none3();
    }
  })(), List$Empty$const)))), prepend((() => {
    if (show_dropdown) {
      return div(prepend(class$("absolute left-0 right-0 mt-2 rounded-xl bg-dripple-surface " + "border border-dripple-border shadow-xl overflow-hidden"), List$Empty$const), prepend((() => {
        let $ = model.loading;
        let $1 = model.results;
        if ($) {
          if ($1 instanceof Empty) {
            return p(prepend(class$("px-4 py-3 text-sm text-dripple-muted"), List$Empty$const), prepend(text3("Searching..."), List$Empty$const));
          } else {
            let results = $1;
            return ul(prepend(class$("divide-y divide-dripple-border/60 max-h-80 overflow-y-auto"), List$Empty$const), map2(results, (user) => {
              return search_result_row(user, contains(model.pending_usernames, user.username), true);
            }));
          }
        } else if ($1 instanceof Empty) {
          return p(prepend(class$("px-4 py-3 text-sm text-dripple-muted"), List$Empty$const), prepend(text3("No users found"), List$Empty$const));
        } else {
          let results = $1;
          return ul(prepend(class$("divide-y divide-dripple-border/60 max-h-80 overflow-y-auto"), List$Empty$const), map2(results, (user) => {
            return search_result_row(user, contains(model.pending_usernames, user.username), true);
          }));
        }
      })(), List$Empty$const));
    } else {
      return none3();
    }
  })(), List$Empty$const))), List$Empty$const)));
}
function navbar(current_user, search_model) {
  return nav(prepend(class$("flex gap-4 p-2 px-5 justify-between items-center rounded-full bg-dripple-surface border border-dripple-border"), List$Empty$const), prepend(a(prepend(class$("font-bold text-dripple-accent hover:text-dripple-link transition-colors shrink-0"), prepend(href("/"), List$Empty$const)), prepend(text3("Dripple"), List$Empty$const)), prepend((() => {
    if (current_user instanceof Some && search_model instanceof Some) {
      let search3 = search_model[0];
      let _pipe = navbar_user_search(search3);
      return map10(_pipe, (var0) => {
        return new SearchMessage(var0);
      });
    } else {
      return none3();
    }
  })(), prepend(div(prepend(class$("flex gap-4 shrink-0"), List$Empty$const), (() => {
    if (current_user instanceof Some) {
      let user = current_user[0];
      let _block;
      let $ = user.mod_action;
      if ($ instanceof Some) {
        let user_mod_action = $[0];
        _block = user_mod_action instanceof Muted;
      } else {
        _block = true;
      }
      let show_create_post = _block;
      return prepend((() => {
        if (show_create_post) {
          return a(prepend(prevent_default(on_click(NavbarMessage$UserClickedCreatePost$const)), prepend(href("/posts/create"), prepend(class$("flex gap-1 items-center hover:text-dripple-accent transition-colors"), List$Empty$const))), prepend(plus(), prepend(text3("Create Post"), List$Empty$const)));
        } else {
          return none3();
        }
      })(), prepend((() => {
        let $1 = user.role_level >= admin_level;
        if ($1) {
          return a(prepend(href("/reports"), prepend(class$("flex gap-1 items-center hover:text-dripple-accent transition-colors"), List$Empty$const)), prepend(text3("Reports"), List$Empty$const));
        } else {
          return none3();
        }
      })(), prepend(a(prepend(prevent_default(on_click(NavbarMessage$UserClickedLogout$const)), prepend(href("/logout"), prepend(class$("hover:text-dripple-accent transition-colors"), List$Empty$const))), prepend(text3("Logout"), List$Empty$const)), List$Empty$const)));
    } else {
      return prepend(a(prepend(prevent_default(on_click(NavbarMessage$UserClickedRegister$const)), prepend(href("/register"), prepend(class$("hover:text-dripple-accent transition-colors"), List$Empty$const))), prepend(text3("Register"), List$Empty$const)), prepend(a(prepend(prevent_default(on_click(NavbarMessage$UserClickedLogin$const)), prepend(href("/login"), prepend(class$("hover:text-dripple-accent transition-colors"), List$Empty$const))), prepend(text3("Login"), List$Empty$const)), List$Empty$const));
    }
  })()), List$Empty$const))));
}
function user_post_to_display_post(post2, author, author_id) {
  return new DisplayPost(post2.id, post2.title, post2.body, post2.link, post2.image_url, post2.preview, post2.created_at, author, author_id);
}
function followed_post_to_display_post(post2) {
  return new DisplayPost(post2.post_id, post2.title, post2.body, post2.link, post2.image_url, post2.preview, post2.created_at, post2.username, post2.author_id);
}
function action_list(current_route) {
  let link_class = (route) => {
    let _block;
    let $ = isEqual(current_route, route);
    if ($) {
      _block = "font-bold text-dripple-accent";
    } else {
      _block = "text-dripple-text";
    }
    let active = _block;
    return "flex gap-2 hover:text-dripple-accent transition-colors " + active;
  };
  return div(prepend(class$("absolute left-0 flex flex-col ml-16 mt-8 text-lg"), List$Empty$const), prepend(a(prepend(class$(link_class(Route$Profile$const)), prepend(href("/profile"), List$Empty$const)), prepend(square_user_round(), prepend(text3("Profile"), List$Empty$const))), prepend(a(prepend(class$("mt-4 " + link_class(Route$Following$const)), prepend(href("/following"), List$Empty$const)), prepend(users(), prepend(text3("Following"), List$Empty$const))), List$Empty$const)));
}
function profile_list_view(profile) {
  return div(prepend(class$("ml-16"), List$Empty$const), prepend(p(prepend(class$("font-bold mt-2"), List$Empty$const), prepend(text3(profile.username), List$Empty$const)), prepend(p(prepend(class$("mt-2 mb-4"), List$Empty$const), prepend(text3(format_day(from_unix_seconds(profile.created_at))), List$Empty$const)), List$Empty$const)));
}
function post_action_buttons(user, post2, model) {
  let _block;
  if (user instanceof Some) {
    let user$1 = user[0];
    _block = user$1.id === post2.author_id;
  } else {
    _block = false;
  }
  let is_author = _block;
  let can_perform_action = (user2, mod_action) => {
    if (user2 instanceof Some) {
      let user$1 = user2[0];
      let $2 = user$1.mod_action;
      if ($2 instanceof Some) {
        let user_mod_action = $2[0];
        return !isEqual(user_mod_action, mod_action);
      } else {
        return true;
      }
    } else {
      return false;
    }
  };
  let _block$1;
  if (user instanceof Some) {
    let user$1 = user[0];
    _block$1 = user$1.role_level === admin_level;
  } else {
    _block$1 = false;
  }
  let is_admin = _block$1;
  let post_id = to_string(post2.id);
  let is_reported = contains(model.reported_users, post2.author);
  let has_report_button = can_perform_action(user, ModAction$Muted$const) && !is_author && is_admin;
  let is_reposted = contains(model.reposted_posts, post_id);
  let has_repost_button = can_perform_action(user, ModAction$Banned$const) && !is_author;
  let is_shared = contains(model.shared_posts, post_id);
  let _block$2;
  let $ = post2.link;
  if ($ instanceof Some) {
    let link = $[0];
    _block$2 = link;
  } else {
    let $1 = trim(post2.body);
    if ($1 === "") {
      _block$2 = unwrap(post2.title, "");
    } else {
      _block$2 = $1;
    }
  }
  let share_text = _block$2;
  let is_deleting = contains(model.deleting_posts, post_id);
  let has_delete_button = is_author || is_admin;
  return div(prepend(class$("flex gap-5 mt-3 pt-3 border-t border-dripple-border/60 text-sm text-dripple-muted"), List$Empty$const), prepend((() => {
    if (has_repost_button) {
      return button((() => {
        if (is_reposted) {
          return prepend(class$("flex items-center gap-1.5 group cursor-not-allowed"), List$Empty$const);
        } else {
          return prepend(on_click(new UserClickedRepostButton(post2)), prepend(class$("flex items-center gap-1.5 group hover:cursor-pointer"), List$Empty$const));
        }
      })(), prepend(div(prepend(class$("relative w-5 h-5"), List$Empty$const), prepend(repeat2(class$("absolute inset-0 transition-all duration-200 " + (() => {
        if (is_reposted) {
          return "opacity-0 scale-0";
        } else {
          return "opacity-100 scale-100 group-hover:text-dripple-accent";
        }
      })())), prepend(circle_check(prepend(class$("absolute inset-0 text-dripple-success transition-all " + "duration-200 " + (() => {
        if (is_reposted) {
          return "opacity-100 scale-100";
        } else {
          return "opacity-0 scale-0";
        }
      })()), List$Empty$const)), List$Empty$const))), prepend(p(prepend(class$("transition-colors duration-200 " + (() => {
        if (is_reposted) {
          return "text-dripple-success";
        } else {
          return "text-dripple-muted group-hover:text-dripple-accent";
        }
      })()), List$Empty$const), prepend(text3((() => {
        if (is_reposted) {
          return "Reposted";
        } else {
          return "Repost";
        }
      })()), List$Empty$const)), List$Empty$const)));
    } else {
      return none3();
    }
  })(), prepend(button((() => {
    if (is_shared) {
      return prepend(class$("flex items-center gap-1.5 cursor-not-allowed "), prepend(class$("text-dripple-success group"), List$Empty$const));
    } else {
      return prepend(class$("flex items-center gap-1.5 cursor-pointer group"), prepend(on_click(new UserClickedShareButton(post_id, share_text)), List$Empty$const));
    }
  })(), prepend(div(prepend(class$("relative w-5 h-5"), List$Empty$const), prepend(share(prepend(class$("absolute inset-0"), prepend(class$(" group-hover:text-dripple-accent transition-all duration-200" + (() => {
    if (is_shared) {
      return " opacity-0 scale-0";
    } else {
      return " opacity-100 scale-100";
    }
  })()), List$Empty$const))), prepend(circle_check(prepend(class$("absolute inset-0 text-dripple-success transition-all duration-200" + (() => {
    if (is_shared) {
      return " opacity-100 scale-100";
    } else {
      return " opacity-0 scale-0";
    }
  })()), List$Empty$const)), List$Empty$const))), prepend(p(prepend(class$("transition-colors duration-200"), prepend(class$((() => {
    if (is_shared) {
      return " text-dripple-success";
    } else {
      return " group-hover:text-dripple-accent";
    }
  })()), List$Empty$const)), prepend(text3((() => {
    if (is_shared) {
      return "Shared";
    } else {
      return "Share";
    }
  })()), List$Empty$const)), List$Empty$const))), prepend((() => {
    if (has_report_button) {
      return button(prepend((() => {
        if (is_reported) {
          return disabled(true);
        } else {
          return disabled(false);
        }
      })(), prepend(class$("flex items-center gap-1.5 relative group cursor-pointer disabled:opacity-50"), prepend(on_click(new UserClickedReportButton(post2.author)), List$Empty$const))), prepend(div(prepend(class$("relative w-5 h-5"), List$Empty$const), prepend(flag(prepend(class$("absolute inset-0"), prepend(class$(" group-hover:text-dripple-accent transition-all duration-200" + (() => {
        if (is_reported) {
          return " opacity-0 scale-0";
        } else {
          return " opacity-100 scale-100";
        }
      })()), List$Empty$const))), prepend(circle_check(prepend(class$("absolute inset-0 text-dripple-success transition-all duration-200" + (() => {
        if (is_reported) {
          return " opacity-100 scale-100";
        } else {
          return " opacity-0 scale-0";
        }
      })()), List$Empty$const)), List$Empty$const))), prepend(p(prepend(class$("group-hover:text-dripple-accent transition-colors"), List$Empty$const), prepend(text3("Report"), List$Empty$const)), List$Empty$const)));
    } else {
      return none3();
    }
  })(), prepend((() => {
    if (has_delete_button) {
      return button((() => {
        if (is_deleting) {
          return prepend(disabled(true), prepend(class$("flex items-center gap-1.5 relative group cursor-not-allowed opacity-70 text-dripple-warning"), List$Empty$const));
        } else {
          return prepend(class$("flex items-center gap-1.5 relative group cursor-pointer active:scale-95 transition-transform"), prepend(on_click(new UserClickedDeletePostButton(post_id)), List$Empty$const));
        }
      })(), prepend(div(prepend(class$("relative w-5 h-5"), List$Empty$const), prepend(trash_2(prepend(class$("absolute inset-0"), prepend(class$(" group-hover:text-dripple-warning transition-all duration-200" + (() => {
        if (is_deleting) {
          return " opacity-0 scale-0";
        } else {
          return " opacity-100 scale-100";
        }
      })()), List$Empty$const))), prepend(loader_circle(prepend(class$("absolute inset-0 text-dripple-warning transition-all duration-200" + (() => {
        if (is_deleting) {
          return " opacity-100 scale-100 animate-spin";
        } else {
          return " opacity-0 scale-0";
        }
      })()), List$Empty$const)), List$Empty$const))), prepend(p(prepend(class$("transition-colors duration-200 " + (() => {
        if (is_deleting) {
          return "text-dripple-warning";
        } else {
          return "group-hover:text-dripple-warning";
        }
      })()), List$Empty$const), prepend(text3((() => {
        if (is_deleting) {
          return "Deleting...";
        } else {
          return "Delete";
        }
      })()), List$Empty$const)), List$Empty$const)));
    } else {
      return none3();
    }
  })(), List$Empty$const)))));
}
function link_preview_card(link, preview) {
  if (preview instanceof Some) {
    let p2 = preview[0];
    let label2 = unwrap(p2.site_name, p2.domain);
    let heading = unwrap(p2.title, p2.domain);
    return a(prepend(href(link), prepend(target("_blank"), prepend(rel("noopener noreferrer"), prepend(class$("group flex items-stretch rounded-xl border border-dripple-border " + "bg-dripple-base/40 hover:bg-dripple-surface-hover " + "hover:border-dripple-accent/70 transition-colors overflow-hidden"), List$Empty$const)))), prepend((() => {
      let $ = p2.image_url;
      if ($ instanceof Some) {
        let img2 = $[0];
        return div(prepend(class$("w-24 h-24 sm:w-28 sm:h-28 shrink-0 bg-dripple-primary/30 overflow-hidden"), List$Empty$const), prepend(img(prepend(src(img2), prepend(alt(heading), prepend(attribute2("loading", "lazy"), prepend(class$("w-full h-full object-cover"), List$Empty$const))))), List$Empty$const));
      } else {
        return none3();
      }
    })(), prepend(div(prepend(class$("p-3 min-w-0 flex-1 flex flex-col justify-center gap-1"), List$Empty$const), prepend(div(prepend(class$("flex items-center gap-1.5 text-xs text-dripple-muted min-w-0"), List$Empty$const), prepend((() => {
      let $ = p2.favicon_url;
      if ($ instanceof Some) {
        let fav = $[0];
        return img(prepend(src(fav), prepend(alt(""), prepend(class$("w-4 h-4 rounded-sm shrink-0"), List$Empty$const))));
      } else {
        return none3();
      }
    })(), prepend(span(prepend(class$("truncate"), List$Empty$const), prepend(text3(label2), List$Empty$const)), List$Empty$const))), prepend(p(prepend(class$("font-semibold text-base text-dripple-text " + "group-hover:text-dripple-link truncate"), List$Empty$const), prepend(text3(heading), List$Empty$const)), prepend((() => {
      let $ = p2.description;
      if ($ instanceof Some) {
        let desc = $[0];
        return p(prepend(class$("text-sm text-dripple-muted line-clamp-2"), List$Empty$const), prepend(text3(desc), List$Empty$const));
      } else {
        return none3();
      }
    })(), List$Empty$const)))), List$Empty$const)));
  } else {
    return a(prepend(href(link), prepend(target("_blank"), prepend(rel("noopener noreferrer"), prepend(class$("group block rounded-xl border border-dripple-border " + "bg-dripple-base/40 hover:bg-dripple-surface-hover " + "hover:border-dripple-accent/70 transition-colors p-3"), List$Empty$const)))), prepend(p(prepend(class$("text-sm text-dripple-link group-hover:underline break-all"), List$Empty$const), prepend(text3(link), List$Empty$const)), List$Empty$const));
  }
}
function post_content_view(post2) {
  let trimmed_body = trim(post2.body);
  let _block;
  let $ = post2.link;
  if ($ instanceof Some) {
    let link = $[0];
    _block = trimmed_body === link;
  } else {
    _block = false;
  }
  let body_is_only_link = _block;
  let show_body = trimmed_body !== "" && !(body_is_only_link && is_some(post2.preview));
  return div(prepend(class$("space-y-3"), List$Empty$const), prepend((() => {
    let $1 = post2.title;
    if ($1 instanceof Some) {
      let title2 = $1[0];
      return h3(prepend(class$("font-semibold text-lg text-dripple-text break-words"), List$Empty$const), prepend(text3(title2), List$Empty$const));
    } else {
      return none3();
    }
  })(), prepend((() => {
    if (show_body) {
      return p(prepend(class$("text-dripple-text whitespace-pre-wrap break-words"), List$Empty$const), prepend(text3(post2.body), List$Empty$const));
    } else {
      return none3();
    }
  })(), prepend((() => {
    let $1 = post2.image_url;
    if ($1 instanceof Some) {
      let img_url = $1[0];
      return div(prepend(class$("rounded-xl border border-dripple-border overflow-hidden bg-dripple-base/60"), List$Empty$const), prepend(img(prepend(src(img_url), prepend(alt(unwrap(post2.title, "Post image")), prepend(attribute2("loading", "lazy"), prepend(class$("w-full max-h-[32rem] object-contain"), List$Empty$const))))), List$Empty$const));
    } else {
      return none3();
    }
  })(), prepend((() => {
    let $1 = post2.link;
    if ($1 instanceof Some) {
      let link = $1[0];
      return link_preview_card(link, post2.preview);
    } else {
      return none3();
    }
  })(), List$Empty$const)))));
}
function day_key(unix_seconds) {
  return globalThis.Math.trunc(unix_seconds / 86400);
}
function group_post_by_date(posts) {
  let _pipe = posts;
  let _pipe$1 = sort(_pipe, (a2, b) => {
    return compare(b.created_at, a2.created_at);
  });
  let _pipe$2 = chunk(_pipe$1, (post2) => {
    return day_key(post2.created_at);
  });
  return map2(_pipe$2, (group2) => {
    let first;
    if (group2 instanceof Empty) {
      throw makeError("let_assert", FILEPATH, "client/component", 868, "group_post_by_date", "Pattern match failed, no pattern matched the value.", {
        value: group2,
        start: 25136,
        end: 25166,
        pattern_start: 25147,
        pattern_end: 25158
      });
    } else {
      first = group2.head;
    }
    return [day_key(first.created_at), group2];
  });
}
function post_list_view(user, posts, model) {
  return div(prepend(class$("max-w-2xl w-full"), List$Empty$const), prepend((() => {
    if (posts instanceof Empty) {
      return p(prepend(class$("mt-6"), List$Empty$const), prepend(text3("Follow a user to see their posts."), List$Empty$const));
    } else {
      let groups = group_post_by_date(posts);
      return ul(List$Empty$const, map2(groups, (group2) => {
        let day_key$1 = group2[0];
        let posts$1 = group2[1];
        let ts = from_unix_seconds(day_key$1 * 86400);
        return li(prepend(class$("mt-8"), List$Empty$const), prepend(p(prepend(class$("text-xs font-semibold uppercase tracking-wider text-dripple-link mb-2"), List$Empty$const), prepend(text3(format_day(ts)), List$Empty$const)), prepend(ul(prepend(class$("space-y-4"), List$Empty$const), map2(posts$1, (post2) => {
          return li(prepend(class$("bg-dripple-surface border border-dripple-border rounded-xl p-4"), List$Empty$const), prepend((() => {
            if (user instanceof Some) {
              let user$1 = user[0];
              let $ = post2.author_id === user$1.id;
              if ($) {
                return none3();
              } else {
                return p(prepend(class$("pb-2 text-sm text-dripple-muted"), List$Empty$const), prepend(a(prepend(class$("hover:text-dripple-link transition-colors"), prepend(href("/users/" + post2.author), List$Empty$const)), prepend(text3("@" + post2.author), List$Empty$const)), List$Empty$const));
              }
            } else {
              return none3();
            }
          })(), prepend(post_content_view(post2), prepend(post_action_buttons(user, post2, model), List$Empty$const))));
        })), List$Empty$const)));
      }));
    }
  })(), List$Empty$const));
}
function field_input(form2, kind, name2, label2, extra_attrs) {
  let errors = field_error_messages(form2, name2);
  return div(prepend(class$("mb-4"), List$Empty$const), prepend(label(prepend(class$("block mb-2 text-sm text-dripple-text"), List$Empty$const), prepend(text3(label2), List$Empty$const)), prepend(input(prepend(class$(dripple_input()), prepend(type_(kind), prepend(name(name2), prepend(value(field_value(form2, name2)), prepend((() => {
    if (errors instanceof Empty) {
      return none();
    } else {
      return aria_invalid("true");
    }
  })(), extra_attrs)))))), map2(errors, (msg) => {
    return p(prepend(class$("mt-1 text-sm text-dripple-warning"), List$Empty$const), prepend(text3(msg), List$Empty$const));
  }))));
}
function create_report_form() {
  return new$6(field2("reportee", parse_string, (reportee) => {
    return field2("reason", parse_string, (reason) => {
      return success2(new CreateReport(reportee, reason));
    });
  }));
}
function report_modal(reportee) {
  let radio_input_class = "appearance-none w-4 h-4 relative border-2 border-dripple-border " + "checked:border-dripple-accent rounded-full after:content-[''] " + "after:absolute after:inset-[3px] after:rounded-full " + "after:bg-dripple-accent after:scale-0 checked:after:scale-100 " + "transition-colors cursor-pointer";
  let submitted = (fields) => {
    let _pipe = create_report_form();
    let _pipe$1 = add_values(_pipe, fields);
    let _pipe$2 = run2(_pipe$1);
    return new UserSubmittedReportForm(_pipe$2);
  };
  return div(prepend(class$("bg-black/60 fixed inset-0 z-50 flex items-center justify-center"), List$Empty$const), prepend(div(prepend(class$("p-8 bg-dripple-surface rounded-xl border border-dripple-border shadow-xl"), List$Empty$const), prepend(h2(prepend(class$("text-xl font-semibold text-dripple-text"), List$Empty$const), prepend(text3("Report Profile"), List$Empty$const)), prepend(form(prepend(on_submit(submitted), prepend(class$("mt-4 flex flex-col gap-4"), List$Empty$const)), prepend(input(prepend(value(reportee), prepend(type_("hidden"), prepend(name("reportee"), List$Empty$const)))), prepend(fragment2(map2(report_reason, (reason) => {
    return div(prepend(class$("flex items-center gap-2"), List$Empty$const), prepend(input(prepend(class$(radio_input_class), prepend(type_("radio"), prepend(name("reason"), prepend(value(reason), List$Empty$const))))), prepend(label(prepend(for$(reason), List$Empty$const), prepend(text3(reason), List$Empty$const)), List$Empty$const)));
  })), prepend(div(prepend(class$("flex gap-4"), List$Empty$const), prepend(button(prepend(on_click(ReportMessage$UserClickedCancel$const), prepend(dripple_button_secondary(), List$Empty$const)), prepend(text3("Cancel"), List$Empty$const)), prepend(button(prepend(type_("submit"), prepend(dripple_button(), List$Empty$const)), prepend(text3("Submit"), List$Empty$const)), List$Empty$const))), List$Empty$const)))), List$Empty$const))), List$Empty$const));
}
function page_range(from3, to) {
  let $ = from3 > to;
  if ($) {
    return List$Empty$const;
  } else {
    return prepend(new PageNumber(from3), page_range(from3 + 1, to));
  }
}
function page_numbers(current, total_pages) {
  let n = total_pages;
  if (n <= 0) {
    return List$Empty$const;
  } else {
    let n$1 = total_pages;
    if (n$1 <= 7) {
      return page_range(1, n$1);
    } else {
      let _block;
      let $ = current - 1 <= 3;
      if ($) {
        _block = 2;
      } else {
        _block = min(current - 1, total_pages - 1);
      }
      let start5 = _block;
      let _block$1;
      let $1 = current + 1 >= total_pages - 2;
      if ($1) {
        _block$1 = total_pages - 1;
      } else {
        _block$1 = max(current + 1, 2);
      }
      let end = _block$1;
      let middle = page_range(start5, end);
      let _block$2;
      let $2 = start5 > 2;
      if ($2) {
        _block$2 = prepend(new PageNumber(1), prepend(PageItem$Ellipsis$const, List$Empty$const));
      } else {
        _block$2 = prepend(new PageNumber(1), List$Empty$const);
      }
      let leading = _block$2;
      let _block$3;
      let $3 = end < total_pages - 1;
      if ($3) {
        _block$3 = prepend(PageItem$Ellipsis$const, prepend(new PageNumber(total_pages), List$Empty$const));
      } else {
        _block$3 = prepend(new PageNumber(total_pages), List$Empty$const);
      }
      let trailing = _block$3;
      return flatten(prepend(leading, prepend(middle, prepend(trailing, List$Empty$const))));
    }
  }
}
function pagination_view(pagination, loading, on_page_change) {
  let show = pagination.total_pages > 1 || pagination.page > 1;
  if (show) {
    let has_prev = pagination.page > 1;
    let has_next = pagination.page < pagination.total_pages;
    let display_total = max(pagination.total_pages, 1);
    let items = page_numbers(pagination.page, display_total);
    return nav(prepend(attribute2("aria-label", "Pagination"), prepend(class$("flex flex-col items-center gap-3 mt-8 mb-6 pt-4 border-t border-dripple-border/60"), List$Empty$const)), prepend(div(prepend(class$("flex flex-wrap items-center justify-center gap-2"), List$Empty$const), prepend(button(prepend(type_("button"), prepend(disabled(!has_prev || loading), prepend(on_click(on_page_change(pagination.page - 1)), prepend(class$("px-3 py-1.5 rounded-lg text-sm font-medium bg-dripple-surface border border-dripple-border text-dripple-text hover:border-dripple-accent hover:text-dripple-accent transition-colors cursor-pointer disabled:opacity-40 disabled:cursor-not-allowed disabled:hover:border-dripple-border disabled:hover:text-dripple-text"), List$Empty$const)))), prepend(text3("Previous"), List$Empty$const)), append2(map2(items, (item) => {
      if (item instanceof PageNumber) {
        let n = item[0];
        let is_current = n === pagination.page;
        return button(prepend(type_("button"), prepend(disabled(is_current || loading), prepend((() => {
          if (is_current) {
            return attribute2("aria-current", "page");
          } else {
            return none();
          }
        })(), prepend(on_click(on_page_change(n)), prepend(class$((() => {
          if (is_current) {
            return "min-w-9 px-3 py-1.5 rounded-lg text-sm font-semibold bg-dripple-accent text-dripple-base border border-dripple-accent cursor-default";
          } else {
            return "min-w-9 px-3 py-1.5 rounded-lg text-sm font-medium bg-dripple-surface border border-dripple-border text-dripple-text hover:border-dripple-accent hover:text-dripple-accent transition-colors cursor-pointer disabled:opacity-50 disabled:cursor-not-allowed";
          }
        })()), List$Empty$const))))), prepend(text3(to_string(n)), List$Empty$const));
      } else {
        return span(prepend(class$("px-2 py-1.5 text-sm text-dripple-muted select-none"), List$Empty$const), prepend(text3("..."), List$Empty$const));
      }
    }), prepend(button(prepend(type_("button"), prepend(disabled(!has_next || loading), prepend(on_click(on_page_change(pagination.page + 1)), prepend(class$("px-3 py-1.5 rounded-lg text-sm font-medium bg-dripple-surface border border-dripple-border text-dripple-text hover:border-dripple-accent hover:text-dripple-accent transition-colors cursor-pointer disabled:opacity-40 disabled:cursor-not-allowed disabled:hover:border-dripple-border disabled:hover:text-dripple-text"), List$Empty$const)))), prepend(text3("Next"), List$Empty$const)), List$Empty$const)))), prepend(p(prepend(class$("text-xs text-dripple-muted"), List$Empty$const), prepend(text3("Page " + to_string(pagination.page) + " of " + to_string(display_total)), List$Empty$const)), List$Empty$const)));
  } else {
    return none3();
  }
}
function inline_user_search(model) {
  let has_query = trim(model.query) !== "";
  return div(prepend(class$("space-y-3"), List$Empty$const), prepend(h2(prepend(class$("text-xs font-semibold uppercase tracking-wider text-dripple-link"), List$Empty$const), prepend(text3("Find Users"), List$Empty$const)), prepend(div(prepend(class$("relative flex items-center"), List$Empty$const), prepend(span(prepend(class$("pointer-events-none absolute left-3.5 text-dripple-muted flex items-center"), List$Empty$const), prepend(search(List$Empty$const), List$Empty$const)), prepend(input(prepend(type_("text"), prepend(value(model.query), prepend(placeholder("Search users by username..."), prepend(attribute2("aria-label", "Search users by username"), prepend(attribute2("autocomplete", "off"), prepend(on_input((var0) => {
    return new UserTypedSearch(var0);
  }), prepend(on_focus(UserSearchMessage$UserFocusedSearch$const), prepend(on_escape_close(), prepend(class$("w-full rounded-xl bg-dripple-surface border border-dripple-border " + "pl-10 pr-9 py-2.5 text-dripple-text placeholder:text-dripple-muted " + "focus:outline-none focus:border-dripple-accent focus:ring-1 " + "focus:ring-dripple-accent transition-colors"), List$Empty$const)))))))))), prepend((() => {
    let $ = model.query !== "";
    if ($) {
      return button(prepend(type_("button"), prepend(attribute2("aria-label", "Clear search"), prepend(on_click(UserSearchMessage$UserClearedSearch$const), prepend(class$("absolute right-3 text-dripple-muted hover:text-dripple-text " + "transition-colors cursor-pointer flex items-center"), List$Empty$const)))), prepend(x(List$Empty$const), List$Empty$const));
    } else {
      return none3();
    }
  })(), List$Empty$const)))), prepend((() => {
    if (has_query) {
      return div(prepend(class$("rounded-xl bg-dripple-surface border border-dripple-border overflow-hidden"), List$Empty$const), prepend((() => {
        let $ = model.loading;
        let $1 = model.results;
        if ($) {
          if ($1 instanceof Empty) {
            return p(prepend(class$("px-4 py-3 text-sm text-dripple-muted"), List$Empty$const), prepend(text3("Searching..."), List$Empty$const));
          } else {
            let results = $1;
            return ul(prepend(class$("divide-y divide-dripple-border/60"), List$Empty$const), map2(results, (user) => {
              return search_result_row(user, contains(model.pending_usernames, user.username), false);
            }));
          }
        } else if ($1 instanceof Empty) {
          return p(prepend(class$("px-4 py-3 text-sm text-dripple-muted"), List$Empty$const), prepend(text3("No users found"), List$Empty$const));
        } else {
          let results = $1;
          return ul(prepend(class$("divide-y divide-dripple-border/60"), List$Empty$const), map2(results, (user) => {
            return search_result_row(user, contains(model.pending_usernames, user.username), false);
          }));
        }
      })(), List$Empty$const));
    } else {
      return none3();
    }
  })(), List$Empty$const))));
}

// build/dev/javascript/client/client/page/activate.mjs
class UserClickedActivateButton extends CustomType {
  constructor(token) {
    super();
    this.token = token;
  }
}
class ServerActivatedUser extends CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
class Model extends CustomType {
  constructor(token) {
    super();
    this.token = token;
  }
}
function activate_user(token) {
  let url = "/v1/activate?token=" + token;
  let handler = expect_ok_response((var0) => {
    return new ServerActivatedUser(var0);
  });
  return post(url, null$(), handler);
}
function view(model) {
  let $ = model.token;
  if ($ instanceof Some) {
    let token = $[0];
    return div(prepend(class$("mx-auto max-w-2xl"), List$Empty$const), prepend(button(prepend(on_click(new UserClickedActivateButton(token)), prepend(dripple_button(), List$Empty$const)), prepend(text3("Activate Account"), List$Empty$const)), List$Empty$const));
  } else {
    return none3();
  }
}

// build/dev/javascript/client/client/page/create_post.mjs
class SelectedImage extends CustomType {
  constructor(file, name2, preview_url) {
    super();
    this.file = file;
    this.name = name2;
    this.preview_url = preview_url;
  }
}
class Idle extends CustomType {
}
var PreviewState$Idle$const = new Idle;
class Loading extends CustomType {
}
var PreviewState$Loading$const = new Loading;
class Loaded extends CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
class Failed extends CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
class FormPage extends CustomType {
  constructor(title_input, body_input, selected_image, image_error, form_error, submitting, preview_state, previewed_url) {
    super();
    this.title_input = title_input;
    this.body_input = body_input;
    this.selected_image = selected_image;
    this.image_error = image_error;
    this.form_error = form_error;
    this.submitting = submitting;
    this.preview_state = preview_state;
    this.previewed_url = previewed_url;
  }
}
class UserClickedRepost extends CustomType {
  constructor(post2) {
    super();
    this.post = post2;
  }
}
class ServerSavedRepost extends CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
class ServerSavedPost extends CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
class UserTypedTitle extends CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
class UserTypedBody extends CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
class UserSelectedImage extends CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
class UserRemovedImage extends CustomType {
}
var Message$UserRemovedImage$const = new UserRemovedImage;
class UserRequestedPreview extends CustomType {
}
var Message$UserRequestedPreview$const = new UserRequestedPreview;
class ServerReturnedPreview extends CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
class UserSubmittedForm extends CustomType {
}
var Message$UserSubmittedForm$const = new UserSubmittedForm;
var image_input_id = "create-post-image-input";
function init() {
  return new FormPage("", "", Option$None$const, Option$None$const, Option$None$const, false, PreviewState$Idle$const, Option$None$const);
}
function is_supported_image_file(name2, mime_type) {
  let lowered_mime = lowercase(mime_type);
  let lowered_name = lowercase(name2);
  if (lowered_mime === "image/jpeg") {
    return true;
  } else if (lowered_mime === "image/png") {
    return true;
  } else if (lowered_mime === "image/webp") {
    return true;
  } else if (lowered_mime === "") {
    return ends_with(lowered_name, ".jpg") || ends_with(lowered_name, ".jpeg") || ends_with(lowered_name, ".png") || ends_with(lowered_name, ".webp");
  } else {
    return false;
  }
}
function repost(post2) {
  let url = "/v1/posts";
  let body2 = object2(prepend(["title", nullable(post2.title, string4)], prepend(["body", string4(post2.body)], prepend(["image_url", nullable(post2.image_url, string4)], List$Empty$const))));
  return post(url, body2, expect_ok_response((var0) => {
    return new ServerSavedRepost(var0);
  }));
}
function save_post(title2, body2, image) {
  return from2((dispatch2) => {
    let _block;
    if (image instanceof Some) {
      let img2 = image[0];
      _block = submit_post_with_image(title2, body2, img2.file);
    } else {
      _block = submit_post_without_image(title2, body2);
    }
    let req = _block;
    let _pipe = req;
    let _pipe$1 = map_promise(_pipe, (var0) => {
      return new ServerSavedPost(var0);
    });
    tap(_pipe$1, dispatch2);
    return;
  });
}
function fetch_preview(link) {
  let url = "/v1/link-preview";
  let body2 = object2(prepend(["url", string4(trim(link))], List$Empty$const));
  let decoder = field("preview", link_preview_decoder(), (preview) => {
    return success(preview);
  });
  return post(url, body2, expect_json(decoder, (var0) => {
    return new ServerReturnedPreview(var0);
  }));
}
function preview_section(preview_state) {
  if (preview_state instanceof Idle) {
    return none3();
  } else if (preview_state instanceof Loading) {
    return div(prepend(class$("rounded-xl bg-dripple-surface border border-dripple-border p-3 flex items-center gap-3 animate-pulse"), List$Empty$const), prepend(div(prepend(class$("w-20 h-20 rounded-lg bg-dripple-border/50 shrink-0"), List$Empty$const), List$Empty$const), prepend(div(prepend(class$("flex-1 space-y-2"), List$Empty$const), prepend(div(prepend(class$("h-3 w-24 rounded bg-dripple-border/50"), List$Empty$const), List$Empty$const), prepend(div(prepend(class$("h-4 w-3/4 rounded bg-dripple-border/70"), List$Empty$const), List$Empty$const), prepend(div(prepend(class$("h-3 w-full rounded bg-dripple-border/50"), List$Empty$const), List$Empty$const), List$Empty$const)))), List$Empty$const)));
  } else if (preview_state instanceof Loaded) {
    let preview = preview_state[0];
    return link_preview_card(preview.url, new Some(preview));
  } else {
    let reason = preview_state[0];
    return p(prepend(class$("text-sm text-dripple-warning"), List$Empty$const), prepend(text3(reason), List$Empty$const));
  }
}
function create_post_view(title_input, body_input, selected_image, image_error, form_error, submitting, preview_state) {
  let detected_url = extract_first_url(body_input);
  let can_submit = !submitting && (trim(body_input) !== "" || is_some(selected_image));
  let on_file_change = on("change", map3(dynamic, (ev) => {
    return new UserSelectedImage(extract_selected_file(ev));
  }));
  return form(prepend(on_submit((_) => {
    return Message$UserSubmittedForm$const;
  }), prepend(method("post"), prepend(class$("max-w-lg mx-auto"), List$Empty$const))), prepend(h1(prepend(class$("text-xl font-bold my-4"), List$Empty$const), prepend(text3("Create a New Post"), List$Empty$const)), prepend((() => {
    if (form_error instanceof Some) {
      let err = form_error[0];
      return p(prepend(class$("mb-3 text-sm text-dripple-warning"), List$Empty$const), prepend(text3(err), List$Empty$const));
    } else {
      return none3();
    }
  })(), prepend(div(prepend(class$("mb-4"), List$Empty$const), prepend(label(prepend(class$("block mb-2 text-sm"), List$Empty$const), prepend(text3("Title "), prepend(span(prepend(class$("text-dripple-muted"), List$Empty$const), prepend(text3("(optional)"), List$Empty$const)), List$Empty$const))), prepend(input(prepend(class$(dripple_input()), prepend(name("title"), prepend(type_("text"), prepend(placeholder("Add a title..."), prepend(maxlength(post_title_max_length), prepend(value(title_input), prepend(on_input((var0) => {
    return new UserTypedTitle(var0);
  }), List$Empty$const)))))))), List$Empty$const))), prepend(div(prepend(class$("mb-3"), List$Empty$const), prepend(div(prepend(class$("flex items-center justify-between mb-2"), List$Empty$const), prepend(label(prepend(class$("text-sm"), List$Empty$const), prepend(text3("Body"), List$Empty$const)), prepend((() => {
    if (detected_url instanceof Some) {
      return button(prepend(type_("button"), prepend(class$("px-2.5 py-1 rounded-md bg-dripple-surface border border-dripple-border text-xs " + "text-dripple-link hover:border-dripple-accent hover:bg-dripple-surface-hover transition-colors cursor-pointer"), prepend(on_click(Message$UserRequestedPreview$const), List$Empty$const))), prepend(text3("Preview link"), List$Empty$const));
    } else {
      return none3();
    }
  })(), List$Empty$const))), prepend(textarea(prepend(class$(dripple_input() + " min-h-28 resize-y"), prepend(name("body"), prepend(rows(4), prepend(maxlength(post_body_max_length), prepend(placeholder("Write something or paste a link..."), prepend(on_input((var0) => {
    return new UserTypedBody(var0);
  }), prepend(on_blur(Message$UserRequestedPreview$const), List$Empty$const))))))), body_input), List$Empty$const))), prepend(preview_section(preview_state), prepend(div(prepend(class$("mt-4 mb-4"), List$Empty$const), prepend(label(prepend(class$("block mb-2 text-sm"), List$Empty$const), prepend(text3("Image "), prepend(span(prepend(class$("text-dripple-muted"), List$Empty$const), prepend(text3("(optional — JPG, PNG, or WebP, max 30 MB)"), List$Empty$const)), List$Empty$const))), prepend(input(prepend(id(image_input_id), prepend(name("image"), prepend(type_("file"), prepend(accept(prepend(".jpg", prepend(".jpeg", prepend(".png", prepend(".webp", prepend("image/jpeg", prepend("image/png", prepend("image/webp", List$Empty$const)))))))), prepend(class$("block w-full text-sm text-dripple-muted file:mr-3 file:py-1.5 file:px-3 file:rounded-md " + "file:border file:border-dripple-border file:bg-dripple-surface file:text-dripple-text " + "file:text-sm file:cursor-pointer hover:file:border-dripple-accent hover:file:bg-dripple-surface-hover file:transition-colors"), prepend(on_file_change, List$Empty$const))))))), prepend((() => {
    if (image_error instanceof Some) {
      let err = image_error[0];
      return p(prepend(class$("mt-2 text-sm text-dripple-warning"), List$Empty$const), prepend(text3(err), List$Empty$const));
    } else {
      return none3();
    }
  })(), prepend((() => {
    if (selected_image instanceof Some) {
      let img2 = selected_image[0];
      return div(prepend(class$("mt-3 rounded-xl bg-dripple-surface border border-dripple-border p-2 space-y-2"), List$Empty$const), prepend(img(prepend(src(img2.preview_url), prepend(alt(img2.name), prepend(class$("max-h-72 w-full object-contain rounded-lg bg-dripple-base/60"), List$Empty$const)))), prepend(div(prepend(class$("flex items-center justify-between text-xs"), List$Empty$const), prepend(span(prepend(class$("truncate text-dripple-muted"), List$Empty$const), prepend(text3(img2.name), List$Empty$const)), prepend(button(prepend(type_("button"), prepend(class$("text-dripple-warning hover:underline shrink-0 ml-2 cursor-pointer"), prepend(on_click(Message$UserRemovedImage$const), List$Empty$const))), prepend(text3("Remove"), List$Empty$const)), List$Empty$const))), List$Empty$const)));
    } else {
      return none3();
    }
  })(), List$Empty$const))))), prepend(div(prepend(class$("mt-4"), List$Empty$const), prepend(button(prepend(type_("submit"), prepend(disabled(!can_submit), prepend(dripple_button(), List$Empty$const))), prepend(text3((() => {
    if (submitting) {
      return "Submitting...";
    } else {
      return "Submit";
    }
  })()), List$Empty$const)), List$Empty$const)), List$Empty$const))))))));
}
function view2(model) {
  let title_input = model.title_input;
  let body_input = model.body_input;
  let selected_image = model.selected_image;
  let image_error = model.image_error;
  let form_error = model.form_error;
  let submitting = model.submitting;
  let preview_state = model.preview_state;
  return create_post_view(title_input, body_input, selected_image, image_error, form_error, submitting, preview_state);
}

// build/dev/javascript/client/client/page/follow.mjs
class UserClickedUnfollowButton extends CustomType {
  constructor(username) {
    super();
    this.username = username;
  }
}
class ServerReturnedFollowedUsers extends CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
class SearchMessage2 extends CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
class Model2 extends CustomType {
  constructor(usernames, search3) {
    super();
    this.usernames = usernames;
    this.search = search3;
  }
}
function fetch_followed_users() {
  let url = "/v1/follows";
  let decoder = field("followed_users", list2(string3), (followed_users) => {
    return success(followed_users);
  });
  let handler = expect_json(decoder, (var0) => {
    return new ServerReturnedFollowedUsers(var0);
  });
  return get3(url, handler);
}
function user_list_view(usernames) {
  return fragment2(map2(usernames, (username) => {
    return div(prepend(class$("flex w-full justify-between items-center bg-dripple-surface " + "border border-dripple-border rounded-xl px-4 py-3 mb-3"), List$Empty$const), prepend(a(prepend(class$("text-xl font-medium hover:text-dripple-link transition-colors"), prepend(href("/users/" + username), List$Empty$const)), prepend(text3("@" + username), List$Empty$const)), prepend(button(prepend(on_click(new UserClickedUnfollowButton(username)), prepend(dripple_button(), List$Empty$const)), prepend(text3("Unfollow"), List$Empty$const)), List$Empty$const)));
  }));
}
function view3(model) {
  return div(prepend(class$("flex justify-center"), List$Empty$const), prepend(action_list(Route$Following$const), prepend(div(prepend(class$("max-w-2xl w-full mt-4 space-y-6"), List$Empty$const), prepend((() => {
    let _pipe = inline_user_search(model.search);
    return map10(_pipe, (var0) => {
      return new SearchMessage2(var0);
    });
  })(), prepend(div(List$Empty$const, prepend(h2(prepend(class$("text-xs font-semibold uppercase tracking-wider text-dripple-link mb-3"), List$Empty$const), prepend(text3("Following"), List$Empty$const)), prepend((() => {
    let $ = model.usernames;
    if ($ instanceof Empty) {
      return p(prepend(class$("text-dripple-muted text-sm"), List$Empty$const), prepend(text3("You're not following anyone yet. Search above to find users to follow."), List$Empty$const));
    } else {
      return user_list_view(model.usernames);
    }
  })(), List$Empty$const))), List$Empty$const))), prepend(div(List$Empty$const, List$Empty$const), List$Empty$const))));
}

// build/dev/javascript/client/client/page/home.mjs
class Model3 extends CustomType {
  constructor(auth_user, posts, pagination, loading, post_action) {
    super();
    this.auth_user = auth_user;
    this.posts = posts;
    this.pagination = pagination;
    this.loading = loading;
    this.post_action = post_action;
  }
}
class PostActionMessage extends CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
class UserClickedPage extends CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
function view4(model) {
  return div(prepend(class$("flex justify-center"), List$Empty$const), prepend(div(prepend(class$("max-w-2xl w-full"), List$Empty$const), prepend((() => {
    let _pipe = post_list_view(model.auth_user, map2(model.posts, (post2) => {
      return followed_post_to_display_post(post2);
    }), model.post_action);
    return map10(_pipe, (var0) => {
      return new PostActionMessage(var0);
    });
  })(), prepend(pagination_view(model.pagination, model.loading, (var0) => {
    return new UserClickedPage(var0);
  }), List$Empty$const))), prepend(div(List$Empty$const, List$Empty$const), List$Empty$const)));
}
// build/dev/javascript/glaze_basecoat/glaze/basecoat/button.mjs
function submit(attrs, children) {
  return button(prepend(class$("btn"), prepend(type_("submit"), attrs)), children);
}

// build/dev/javascript/client/client/page/login.mjs
class LoginData extends CustomType {
  constructor(email, password) {
    super();
    this.email = email;
    this.password = password;
  }
}
class Model4 extends CustomType {
  constructor(form2, error) {
    super();
    this.form = form2;
    this.error = error;
  }
}
class UserSubmittedLoginForm extends CustomType {
  constructor(result) {
    super();
    this.result = result;
  }
}
class ServerReturnedLoginInfo extends CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
class Login2 extends CustomType {
  constructor(token, user) {
    super();
    this.token = token;
    this.user = user;
  }
}
function login_form() {
  return new$6(field2("email", (() => {
    let _pipe = parse_email;
    let _pipe$1 = check_not_empty(_pipe);
    return check_string_length_less_than(_pipe$1, email_max_length);
  })(), (email) => {
    return field2("password", (() => {
      let _pipe = parse_string;
      let _pipe$1 = check_not_empty(_pipe);
      let _pipe$2 = check_string_length_more_than(_pipe$1, password_min_length);
      return check_string_length_less_than(_pipe$2, password_max_length);
    })(), (password) => {
      return success2(new LoginData(email, password));
    });
  }));
}
function login_decoder() {
  return field("token", string3, (token) => {
    return field("user", auth_user_decoder(), (user) => {
      return success(new Login2(token, user));
    });
  });
}
function do_login(login_form2) {
  let url = "/v1/tokens";
  let handler = expect_json(login_decoder(), (var0) => {
    return new ServerReturnedLoginInfo(var0);
  });
  let body2 = object2(prepend(["email", string4(login_form2.email)], prepend(["password", string4(login_form2.password)], List$Empty$const)));
  return post(url, body2, handler);
}
function form_view(form2, err) {
  let handle_submit = (values3) => {
    let _pipe = form2;
    let _pipe$1 = add_values(_pipe, values3);
    let _pipe$2 = run2(_pipe$1);
    return new UserSubmittedLoginForm(_pipe$2);
  };
  return div(prepend(class$("max-w-sm mx-auto"), List$Empty$const), prepend(h1(prepend(class$("pt-8 font-bold text-xl text-dripple-text"), List$Empty$const), prepend(text3("Login"), List$Empty$const)), prepend(form(prepend(class$("my-4"), prepend(on_submit(handle_submit), List$Empty$const)), prepend(div(List$Empty$const, List$Empty$const), prepend(field_input(form2, "email", "email", "Email", prepend(required(true), prepend(maxlength(email_max_length), List$Empty$const))), prepend(field_input(form2, "password", "password", "Password", prepend(required(true), prepend(maxlength(password_max_length), List$Empty$const))), prepend((() => {
    if (err instanceof Some) {
      let err$1 = err[0];
      return p(prepend(class$("text-dripple-warning text-sm mb-2"), List$Empty$const), prepend(text3(err$1), List$Empty$const));
    } else {
      return none3();
    }
  })(), prepend(submit(prepend(dripple_button(), List$Empty$const), prepend(text3("Login"), List$Empty$const)), List$Empty$const)))))), List$Empty$const)));
}
function view5(model) {
  let form2 = model.form;
  let error = model.error;
  return form_view(form2, error);
}

// build/dev/javascript/client/client/page/profile.mjs
class Model5 extends CustomType {
  constructor(profile, post_action, current_user, loading) {
    super();
    this.profile = profile;
    this.post_action = post_action;
    this.current_user = current_user;
    this.loading = loading;
  }
}
class PostActionMessage2 extends CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
class UserClickedPage2 extends CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
class ServerReturnedAuthUserProfile extends CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
function fetch_auth_user_profile(page) {
  let url = "/v1/me/posts?page=" + to_string(page) + "&limit=" + to_string(default_page_size);
  let handler = expect_json(user_profile_decoder(), (var0) => {
    return new ServerReturnedAuthUserProfile(var0);
  });
  return get3(url, handler);
}
function view6(model) {
  let $ = model.profile;
  if ($ instanceof Some) {
    let profile = $[0];
    return div(prepend(class$("flex justify-center gap-6 pt-4 px-4"), List$Empty$const), prepend(div(prepend(class$("max-w-2xl w-full"), List$Empty$const), prepend((() => {
      let _pipe = post_list_view(model.current_user, map2(profile.posts, (post2) => {
        return user_post_to_display_post(post2, profile.username, profile.id);
      }), model.post_action);
      return map10(_pipe, (var0) => {
        return new PostActionMessage2(var0);
      });
    })(), prepend(pagination_view(profile.pagination, model.loading, (var0) => {
      return new UserClickedPage2(var0);
    }), List$Empty$const))), prepend(profile_list_view(profile), List$Empty$const)));
  } else {
    return none3();
  }
}

// build/dev/javascript/glaze_basecoat/glaze/basecoat/input.mjs
function input2(attrs) {
  return input(prepend(class$("input"), prepend(type_("text"), attrs)));
}
function email(attrs) {
  return input(prepend(class$("input"), prepend(type_("email"), attrs)));
}
function password(attrs) {
  return input(prepend(class$("input"), prepend(type_("password"), attrs)));
}

// build/dev/javascript/glaze_basecoat/glaze/basecoat/label.mjs
function label2(attrs, children) {
  return label(prepend(class$("label"), attrs), children);
}

// build/dev/javascript/client/client/page/register.mjs
class RegisterForm extends CustomType {
  constructor(username, email2, password2) {
    super();
    this.username = username;
    this.email = email2;
    this.password = password2;
  }
}
class FormPage2 extends CustomType {
  constructor(form2) {
    super();
    this.form = form2;
  }
}
class UserSubmittedRegisterForm extends CustomType {
  constructor(result) {
    super();
    this.result = result;
  }
}
class ServerCreatedUser extends CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
function register_form() {
  return new$6(field2("username", parse_string, (username) => {
    return field2("email", parse_email, (email2) => {
      return field2("password", parse_string, (password2) => {
        return success2(new RegisterForm(username, email2, password2));
      });
    });
  }));
}
function register(form2) {
  let url = "/v1/register";
  let handler = expect_ok_response((var0) => {
    return new ServerCreatedUser(var0);
  });
  let body2 = object2(prepend(["username", string4(form2.username)], prepend(["email", string4(form2.email)], prepend(["password", string4(form2.password)], List$Empty$const))));
  return post(url, body2, handler);
}
function register_view(form2) {
  let input_class = dripple_input() + " mb-3";
  let submitted = (fields) => {
    let _pipe = form2;
    let _pipe$1 = add_values(_pipe, fields);
    let _pipe$2 = run2(_pipe$1);
    return new UserSubmittedRegisterForm(_pipe$2);
  };
  return form(prepend(on_submit(submitted), prepend(method("post"), prepend(class$("max-w-sm mx-auto"), List$Empty$const))), prepend(h1(prepend(class$("text-xl font-bold my-4 text-dripple-text"), List$Empty$const), prepend(text3("Create a New Account"), List$Empty$const)), prepend(label2(prepend(class$("block mb-1 text-sm text-dripple-text"), List$Empty$const), prepend(text3("Username"), List$Empty$const)), prepend(input2(prepend(class$(input_class), prepend(name("username"), prepend(value(field_value(form2, "username")), prepend(minlength(username_min_length), prepend(maxlength(username_max_length), prepend(required(true), List$Empty$const))))))), prepend(label2(prepend(class$("block mb-1 text-sm text-dripple-text"), List$Empty$const), prepend(text3("Email"), List$Empty$const)), prepend(email(prepend(class$(input_class), prepend(name("email"), prepend(value(field_value(form2, "email")), prepend(maxlength(email_max_length), prepend(required(true), List$Empty$const)))))), prepend(label2(prepend(class$("block mb-1 text-sm text-dripple-text"), List$Empty$const), prepend(text3("Password"), List$Empty$const)), prepend(password(prepend(class$(input_class), prepend(name("password"), prepend(value(field_value(form2, "password")), prepend(minlength(password_min_length), prepend(maxlength(password_max_length), prepend(required(true), List$Empty$const))))))), prepend(button(prepend(type_("submit"), prepend(dripple_button(), List$Empty$const)), prepend(text3("Create Account"), List$Empty$const)), List$Empty$const)))))))));
}
function view7(model) {
  let form2 = model.form;
  return register_view(form2);
}

// build/dev/javascript/client/client/page/report.mjs
class Model6 extends CustomType {
  constructor(current_user, reports) {
    super();
    this.current_user = current_user;
    this.reports = reports;
  }
}
class UserClickedMuteButton extends CustomType {
  constructor(username) {
    super();
    this.username = username;
  }
}
class UserClickedBanButton extends CustomType {
  constructor(username) {
    super();
    this.username = username;
  }
}
class UserClickedDismissButton extends CustomType {
  constructor(report_id) {
    super();
    this.report_id = report_id;
  }
}
class ServerReturnedPendingReports extends CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
class ServerBannedUser extends CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
class ServerMutedUser extends CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
class ServerDismissedReport extends CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
function fetch_pending_reports() {
  let url = "/v1/reports";
  let decoder = field("reports", list2(report_decoder()), (reports) => {
    return success(reports);
  });
  let handler = expect_json(decoder, (var0) => {
    return new ServerReturnedPendingReports(var0);
  });
  return get3(url, handler);
}
function ban_user(reportee) {
  let url = "/v1/bans";
  let body2 = object2(prepend(["reportee", string4(reportee)], List$Empty$const));
  let handler = expect_ok_response((var0) => {
    return new ServerBannedUser(var0);
  });
  return post(url, body2, handler);
}
function mute_user(reportee) {
  let url = "/v1/mutes";
  let body2 = object2(prepend(["reportee", string4(reportee)], List$Empty$const));
  let handler = expect_ok_response((var0) => {
    return new ServerMutedUser(var0);
  });
  return post(url, body2, handler);
}
function dismiss_report(id2) {
  let url = "/v1/reports";
  let body2 = object2(prepend(["id", int3(id2)], prepend(["status", string4("dismissed")], List$Empty$const)));
  let handler = expect_ok_response((var0) => {
    return new ServerDismissedReport(var0);
  });
  return patch(url, body2, handler);
}
function view8(model) {
  let $ = model.current_user;
  if ($ instanceof Some) {
    let user = $[0];
    echo(user.role_level, undefined, "src/client/page/report.gleam", 74);
    let $1 = user.role_level >= admin_level;
    if ($1) {
      echo(model.reports, undefined, "src/client/page/report.gleam", 78);
      return table(prepend(class$("mx-auto mt-8 bg-dripple-surface border border-dripple-border rounded-xl overflow-hidden border-collapse"), List$Empty$const), append2(prepend(tr(prepend(class$("bg-dripple-base/40 text-dripple-link"), List$Empty$const), prepend(th(prepend(class$("border border-dripple-border p-3 text-left"), List$Empty$const), prepend(text3("Reporter"), List$Empty$const)), prepend(th(prepend(class$("border border-dripple-border p-3 text-left"), List$Empty$const), prepend(text3("Reportee"), List$Empty$const)), prepend(th(prepend(class$("border border-dripple-border p-3 text-left"), List$Empty$const), prepend(text3("Reason"), List$Empty$const)), prepend(th(prepend(class$("border border-dripple-border p-3 text-left"), List$Empty$const), prepend(text3("Status"), List$Empty$const)), prepend(th(prepend(class$("border border-dripple-border p-3 text-left"), List$Empty$const), prepend(text3("Created At"), List$Empty$const)), prepend(th(prepend(class$("border border-dripple-border p-3 text-left"), List$Empty$const), prepend(text3("Action"), List$Empty$const)), List$Empty$const))))))), List$Empty$const), map2(model.reports, (report) => {
        return tr(prepend(class$("hover:bg-dripple-surface-hover transition-colors"), List$Empty$const), prepend(td(prepend(class$("border border-dripple-border p-3"), List$Empty$const), prepend(text3(report.reporter), List$Empty$const)), prepend(td(prepend(class$("border border-dripple-border p-3"), List$Empty$const), prepend(text3(report.reportee), List$Empty$const)), prepend(td(prepend(class$("border border-dripple-border p-3"), List$Empty$const), prepend(text3(report.reason), List$Empty$const)), prepend(td(prepend(class$("border border-dripple-border p-3"), List$Empty$const), prepend(text3(report.status), List$Empty$const)), prepend(td(prepend(class$("border border-dripple-border p-3 text-dripple-muted"), List$Empty$const), prepend(text3((() => {
          let ts = from_unix_seconds(report.created_at);
          let $2 = to_calendar(ts, local_offset());
          let date2 = $2[0];
          return to_string(date2.day) + " " + month_to_string(date2.month) + ", " + to_string(date2.year);
        })()), List$Empty$const)), prepend(td(prepend(class$("border border-dripple-border p-3 flex gap-3"), List$Empty$const), prepend(button(prepend(on_click(new UserClickedMuteButton(report.reporter)), prepend(class$("text-dripple-link hover:underline hover:cursor-pointer"), List$Empty$const)), prepend(text3("Mute"), List$Empty$const)), prepend(button(prepend(on_click(new UserClickedBanButton(report.reportee)), prepend(class$("text-dripple-warning hover:underline hover:cursor-pointer"), List$Empty$const)), prepend(text3("Ban"), List$Empty$const)), prepend(button(prepend(on_click(new UserClickedDismissButton(report.id)), prepend(class$("text-dripple-muted hover:text-dripple-text hover:underline hover:cursor-pointer"), List$Empty$const)), prepend(text3("Dismiss"), List$Empty$const)), List$Empty$const)))), List$Empty$const)))))));
      })));
    } else {
      return none3();
    }
  } else {
    return none3();
  }
}
function echo(value3, message2, file, line) {
  const grey = "\x1B[90m";
  const reset_color = "\x1B[39m";
  const file_line = `${file}:${line}`;
  const inspector = new Echo$Inspector;
  const string_value = inspector.inspect(value3);
  const string_message = message2 === undefined ? "" : " " + message2;
  if (globalThis.process?.stderr?.write) {
    const string6 = `${grey}${file_line}${reset_color}${string_message}
${string_value}
`;
    globalThis.process.stderr.write(string6);
  } else if (globalThis.Deno) {
    const string6 = `${grey}${file_line}${reset_color}${string_message}
${string_value}
`;
    globalThis.Deno.stderr.writeSync(new TextEncoder().encode(string6));
  } else {
    const string6 = `${file_line}${string_message}
${string_value}`;
    globalThis.console.log(string6);
  }
  return value3;
}

class Echo$Inspector {
  #references = new globalThis.Set;
  #isDict(value3) {
    try {
      const empty_dict = make();
      const dict_class = empty_dict.constructor;
      return value3 instanceof dict_class;
    } catch {
      return false;
    }
  }
  #float(float3) {
    const string6 = float3.toString().replace("+", "");
    if (string6.indexOf(".") >= 0) {
      return string6;
    } else {
      const index5 = string6.indexOf("e");
      if (index5 >= 0) {
        return string6.slice(0, index5) + ".0" + string6.slice(index5);
      } else if (globalThis.Number.isInteger(float3)) {
        return string6 + ".0";
      } else {
        return "//js(" + string6 + ")";
      }
    }
  }
  inspect(v) {
    const t = typeof v;
    if (v === true)
      return "True";
    if (v === false)
      return "False";
    if (v === null)
      return "//js(null)";
    if (v === undefined)
      return "Nil";
    if (t === "string")
      return this.#string(v);
    if (t === "bigint" || globalThis.Number.isSafeInteger(v))
      return v.toString();
    if (t === "number")
      return this.#float(v);
    if (v instanceof UtfCodepoint)
      return this.#utfCodepoint(v);
    if (v instanceof BitArray)
      return this.#bit_array(v);
    if (v instanceof globalThis.RegExp)
      return `//js(${v})`;
    if (v instanceof globalThis.Date)
      return `//js(Date("${v.toISOString()}"))`;
    if (v instanceof globalThis.Error)
      return `//js(${v.toString()})`;
    if (v instanceof globalThis.Function) {
      const args = [];
      for (const i of globalThis.Array(v.length).keys())
        args.push(globalThis.String.fromCharCode(i + 97));
      return `//fn(${args.join(", ")}) { ... }`;
    }
    if (this.#references.size === this.#references.add(v).size) {
      return "//js(circular reference)";
    }
    let printed;
    if (globalThis.Array.isArray(v)) {
      printed = `#(${v.map((v2) => this.inspect(v2)).join(", ")})`;
    } else if (v instanceof List) {
      printed = this.#list(v);
    } else if (v instanceof CustomType) {
      printed = this.#customType(v);
    } else if (this.#isDict(v)) {
      printed = this.#dict(v);
    } else if (v instanceof Set) {
      return `//js(Set(${[...v].map((v2) => this.inspect(v2)).join(", ")}))`;
    } else {
      printed = this.#object(v);
    }
    this.#references.delete(v);
    return printed;
  }
  #object(v) {
    const name2 = globalThis.Object.getPrototypeOf(v)?.constructor?.name || "Object";
    const props = [];
    for (const k of globalThis.Object.keys(v)) {
      props.push(`${this.inspect(k)}: ${this.inspect(v[k])}`);
    }
    const body2 = props.length ? " " + props.join(", ") + " " : "";
    const head = name2 === "Object" ? "" : name2 + " ";
    return `//js(${head}{${body2}})`;
  }
  #dict(map11) {
    let body2 = "dict.from_list([";
    let first = true;
    let key_value_pairs = fold(map11, [], (pairs, key2, value3) => {
      pairs.push([key2, value3]);
      return pairs;
    });
    key_value_pairs.sort();
    key_value_pairs.forEach(([key2, value3]) => {
      if (!first)
        body2 = body2 + ", ";
      body2 = body2 + "#(" + this.inspect(key2) + ", " + this.inspect(value3) + ")";
      first = false;
    });
    return body2 + "])";
  }
  #customType(record) {
    const props = globalThis.Object.keys(record).map((label3) => {
      const value3 = this.inspect(record[label3]);
      return isNaN(parseInt(label3)) ? `${label3}: ${value3}` : value3;
    }).join(", ");
    return props ? `${record.constructor.name}(${props})` : record.constructor.name;
  }
  #list(list4) {
    if (list4 instanceof Empty) {
      return "[]";
    }
    let char_out = 'charlist.from_string("';
    let list_out = "[";
    let current = list4;
    while (current instanceof NonEmpty) {
      let element4 = current.head;
      current = current.tail;
      if (list_out !== "[") {
        list_out += ", ";
      }
      list_out += this.inspect(element4);
      if (char_out) {
        if (globalThis.Number.isInteger(element4) && element4 >= 32 && element4 <= 126) {
          char_out += globalThis.String.fromCharCode(element4);
        } else {
          char_out = null;
        }
      }
    }
    if (char_out) {
      return char_out + '")';
    } else {
      return list_out + "]";
    }
  }
  #string(str) {
    let new_str = '"';
    for (let i = 0;i < str.length; i++) {
      const char = str[i];
      switch (char) {
        case `
`:
          new_str += "\\n";
          break;
        case "\r":
          new_str += "\\r";
          break;
        case "\t":
          new_str += "\\t";
          break;
        case "\f":
          new_str += "\\f";
          break;
        case "\\":
          new_str += "\\\\";
          break;
        case '"':
          new_str += "\\\"";
          break;
        default:
          if (char < " " || char > "~" && char < " ") {
            new_str += "\\u{" + char.charCodeAt(0).toString(16).toUpperCase().padStart(4, "0") + "}";
          } else {
            new_str += char;
          }
      }
    }
    new_str += '"';
    return new_str;
  }
  #utfCodepoint(codepoint2) {
    return `//utfcodepoint(${globalThis.String.fromCodePoint(codepoint2.value)})`;
  }
  #bit_array(bits2) {
    if (bits2.bitSize === 0) {
      return "<<>>";
    }
    let acc = "<<";
    for (let i = 0;i < bits2.byteSize - 1; i++) {
      acc += bits2.byteAt(i).toString();
      acc += ", ";
    }
    if (bits2.byteSize * 8 === bits2.bitSize) {
      acc += bits2.byteAt(bits2.byteSize - 1).toString();
    } else {
      const trailingBitsCount = bits2.bitSize % 8;
      acc += bits2.byteAt(bits2.byteSize - 1) >> 8 - trailingBitsCount;
      acc += `:size(${trailingBitsCount})`;
    }
    acc += ">>";
    return acc;
  }
}

// build/dev/javascript/client/client/page/user.mjs
class UserClickedFollow extends CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
class UserClickedUnfollow extends CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
class UserClickedPage3 extends CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
class PostActionMessage3 extends CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
class ServerCreatedFollower extends CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
class ServerDeletedFollower extends CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
class Model7 extends CustomType {
  constructor(profile, current_user, post_action, loading) {
    super();
    this.profile = profile;
    this.current_user = current_user;
    this.post_action = post_action;
    this.loading = loading;
  }
}
function follow_user(username) {
  let url = "/v1/users/" + username + "/followers";
  let handler = expect_ok_response((var0) => {
    return new ServerCreatedFollower(var0);
  });
  return post(url, null$(), handler);
}
function unfollow_user(username) {
  let url = "/v1/users/" + username + "/followers";
  let handler = expect_ok_response((var0) => {
    return new ServerDeletedFollower(var0);
  });
  return delete$2(url, null$(), handler);
}
function profile_list_view2(profile, current_user) {
  return div(prepend(class$("ml-16"), List$Empty$const), prepend(p(prepend(class$("font-bold mt-2"), List$Empty$const), prepend(text3(profile.username), List$Empty$const)), prepend(p(prepend(class$("mt-2 mb-4"), List$Empty$const), prepend(text3(format_day(from_unix_seconds(profile.created_at))), List$Empty$const)), prepend((() => {
    if (current_user instanceof Some) {
      let user = current_user[0];
      let $ = contains(profile.followees, user.id);
      if ($) {
        return button(prepend(on_click(new UserClickedUnfollow(profile.username)), prepend(dripple_button(), List$Empty$const)), prepend(text3("Unfollow"), List$Empty$const));
      } else {
        return button(prepend(on_click(new UserClickedFollow(profile.username)), prepend(dripple_button(), List$Empty$const)), prepend(text3("Follow"), List$Empty$const));
      }
    } else {
      return none3();
    }
  })(), List$Empty$const))));
}
function view9(model) {
  let $ = model.profile;
  if ($ instanceof Some) {
    let profile = $[0];
    return div(prepend(class$("flex justify-center gap-6 pt-4 px-4"), List$Empty$const), prepend(div(prepend(class$("max-w-2xl w-full"), List$Empty$const), prepend((() => {
      let _pipe = post_list_view((() => {
        let $1 = model.current_user;
        if ($1 instanceof Some) {
          return $1;
        } else {
          return $1;
        }
      })(), map2(profile.posts, (post2) => {
        return user_post_to_display_post(post2, profile.username, profile.id);
      }), model.post_action);
      return map10(_pipe, (var0) => {
        return new PostActionMessage3(var0);
      });
    })(), prepend(pagination_view(profile.pagination, model.loading, (var0) => {
      return new UserClickedPage3(var0);
    }), List$Empty$const))), prepend(profile_list_view2(profile, model.current_user), List$Empty$const)));
  } else {
    return none3();
  }
}

// build/dev/javascript/client/client/page_model.mjs
class Home2 extends CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
class Login3 extends CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
class Register2 extends CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
class Logout2 extends CustomType {
}
var PageModel$Logout$const = new Logout2;
class CreatePost2 extends CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
class NotFound2 extends CustomType {
}
var PageModel$NotFound$const = new NotFound2;
class User2 extends CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
class Activate2 extends CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
class Following2 extends CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
class Profile2 extends CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
class Report3 extends CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
function init2(route) {
  if (route instanceof Home) {
    return new Home2(new Model3(Option$None$const, List$Empty$const, pagination_from_total(1, default_page_size, 0), false, new PostActionModel(List$Empty$const, List$Empty$const, List$Empty$const, List$Empty$const)));
  } else if (route instanceof CreatePost) {
    return new CreatePost2(init());
  } else if (route instanceof Login) {
    return new Login3(new Model4(login_form(), Option$None$const));
  } else if (route instanceof Register) {
    return new Register2(new FormPage2(register_form()));
  } else if (route instanceof Logout) {
    return PageModel$Logout$const;
  } else if (route instanceof NotFound) {
    return PageModel$NotFound$const;
  } else if (route instanceof User) {
    return new User2(new Model7(Option$None$const, Option$None$const, new PostActionModel(List$Empty$const, List$Empty$const, List$Empty$const, List$Empty$const), false));
  } else if (route instanceof Activate) {
    return new Activate2(new Model(Option$None$const));
  } else if (route instanceof Following) {
    return new Following2(new Model2(List$Empty$const, empty_user_search()));
  } else if (route instanceof Profile) {
    return new Profile2(new Model5(Option$None$const, new PostActionModel(List$Empty$const, List$Empty$const, List$Empty$const, List$Empty$const), Option$None$const, false));
  } else {
    return new Report3(new Model6(Option$None$const, List$Empty$const));
  }
}

// build/dev/javascript/client/client.mjs
var FILEPATH2 = "src/client.gleam";

class LoggedIn extends CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
class Public extends CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}
class SharedState extends CustomType {
  constructor(profile, pending_share, shared_posts, current_route, current_page, loading_posts, page_model, error) {
    super();
    this.profile = profile;
    this.pending_share = pending_share;
    this.shared_posts = shared_posts;
    this.current_route = current_route;
    this.current_page = current_page;
    this.loading_posts = loading_posts;
    this.page_model = page_model;
    this.error = error;
  }
}
class LoggedInModel extends CustomType {
  constructor(shared_state, pending_repost, reposted_posts, followed_users, posts, home_pagination, current_user, show_report_modal, pending_report, reported_users, deleting_posts, reports, navbar_search, following_search) {
    super();
    this.shared_state = shared_state;
    this.pending_repost = pending_repost;
    this.reposted_posts = reposted_posts;
    this.followed_users = followed_users;
    this.posts = posts;
    this.home_pagination = home_pagination;
    this.current_user = current_user;
    this.show_report_modal = show_report_modal;
    this.pending_report = pending_report;
    this.reported_users = reported_users;
    this.deleting_posts = deleting_posts;
    this.reports = reports;
    this.navbar_search = navbar_search;
    this.following_search = following_search;
  }
}
class NavbarSearch extends CustomType {
}
var SearchTarget$NavbarSearch$const = new NavbarSearch;

class FollowingSearch extends CustomType {
}
var SearchTarget$FollowingSearch$const = new FollowingSearch;

class PublicModel extends CustomType {
  constructor(shared_state, token) {
    super();
    this.shared_state = shared_state;
    this.token = token;
  }
}
class NavbarMessage extends CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}

class ReportMessage extends CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}

class HomeMessage extends CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}

class LoginMessage extends CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}

class RegisterMessage extends CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}

class CreatePostMessage extends CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}

class UserProfileMessage extends CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}

class ActivateMessage extends CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}

class FollowingMessage extends CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}

class ProfileMessage extends CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}

class ReportPageMessage extends CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}

class UserClickedShareButton2 extends CustomType {
  constructor(post_id, text4) {
    super();
    this.post_id = post_id;
    this.text = text4;
  }
}

class LinkCopied extends CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}

class ServerLoggedOutUser extends CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}

class ServerReturnedAuthUser extends CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}

class ServerReturnedOptionalAuthUser extends CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}

class ServerReturnedPostList extends CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}

class ServerReturnedUserProfile extends CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}

class ServerCreatedReport extends CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}

class ServerReturnedReportedUsers extends CustomType {
  constructor($0) {
    super();
    this[0] = $0;
  }
}

class ServerDeletedPost extends CustomType {
  constructor(id2, res) {
    super();
    this.id = id2;
    this.res = res;
  }
}

class UserSearchDebounceElapsed extends CustomType {
  constructor(target3, request_id, query) {
    super();
    this.target = target3;
    this.request_id = request_id;
    this.query = query;
  }
}

class ServerReturnedUserSearch extends CustomType {
  constructor(target3, request_id, res) {
    super();
    this.target = target3;
    this.request_id = request_id;
    this.res = res;
  }
}

class ServerFollowedFromSearch extends CustomType {
  constructor(username, res) {
    super();
    this.username = username;
    this.res = res;
  }
}

class ServerUnfollowedFromSearch extends CustomType {
  constructor(username, res) {
    super();
    this.username = username;
    this.res = res;
  }
}
function public_layout(_, view10, message2) {
  return fragment2(prepend(div(prepend(class$("bg-dripple-base text-dripple-text"), prepend(class$("min-h-dvh p-4"), List$Empty$const)), prepend((() => {
    let _pipe = navbar(Option$None$const, Option$None$const);
    return map10(_pipe, (var0) => {
      return new NavbarMessage(var0);
    });
  })(), prepend((() => {
    let _pipe = view10;
    return map10(_pipe, message2);
  })(), List$Empty$const))), List$Empty$const));
}
function view_public(model) {
  let $ = model.shared_state.current_route;
  if ($ instanceof Home) {
    return none3();
  } else if ($ instanceof CreatePost) {
    return none3();
  } else if ($ instanceof Login) {
    return public_layout(model, view5((() => {
      let $1 = model.shared_state.page_model;
      if ($1 instanceof Login3) {
        let model$1 = $1[0];
        return model$1;
      } else {
        return new Model4(login_form(), Option$None$const);
      }
    })()), (var0) => {
      return new LoginMessage(var0);
    });
  } else if ($ instanceof Register) {
    return public_layout(model, view7((() => {
      let $1 = model.shared_state.page_model;
      if ($1 instanceof Register2) {
        let model$1 = $1[0];
        return model$1;
      } else {
        return new FormPage2(register_form());
      }
    })()), (var0) => {
      return new RegisterMessage(var0);
    });
  } else if ($ instanceof Logout) {
    return none3();
  } else if ($ instanceof NotFound) {
    return none3();
  } else if ($ instanceof User) {
    return public_layout(model, view9(new Model7(model.shared_state.profile, Option$None$const, new PostActionModel(List$Empty$const, model.shared_state.shared_posts, List$Empty$const, List$Empty$const), model.shared_state.loading_posts)), (var0) => {
      return new UserProfileMessage(var0);
    });
  } else if ($ instanceof Activate) {
    return public_layout(model, view(new Model(model.token)), (var0) => {
      return new ActivateMessage(var0);
    });
  } else if ($ instanceof Following) {
    return none3();
  } else if ($ instanceof Profile) {
    return none3();
  } else {
    return none3();
  }
}
function layout(model, view10, message2) {
  return fragment2(prepend(div(prepend(class$("bg-dripple-base text-dripple-text"), prepend(class$("min-h-dvh p-4"), List$Empty$const)), prepend((() => {
    let _pipe = navbar(model.current_user, new Some(model.navbar_search));
    return map10(_pipe, (var0) => {
      return new NavbarMessage(var0);
    });
  })(), prepend((() => {
    let $ = model.current_user;
    if ($ instanceof Some) {
      return action_list(model.shared_state.current_route);
    } else {
      return none3();
    }
  })(), prepend((() => {
    let _pipe = view10;
    return map10(_pipe, message2);
  })(), prepend((() => {
    let $ = model.show_report_modal;
    if ($) {
      let $1 = model.pending_report;
      if ($1 instanceof Some) {
        let username = $1[0];
        let _pipe = report_modal(username);
        return map10(_pipe, (var0) => {
          return new ReportMessage(var0);
        });
      } else {
        return none3();
      }
    } else {
      return none3();
    }
  })(), List$Empty$const))))), List$Empty$const));
}
function view_logged_in(model) {
  let $ = model.shared_state.current_route;
  if ($ instanceof Home) {
    return layout(model, view4(new Model3(model.current_user, model.posts, model.home_pagination, model.shared_state.loading_posts, new PostActionModel(model.reposted_posts, model.shared_state.shared_posts, model.reported_users, model.deleting_posts))), (var0) => {
      return new HomeMessage(var0);
    });
  } else if ($ instanceof CreatePost) {
    return layout(model, view2((() => {
      let $1 = model.shared_state.page_model;
      if ($1 instanceof CreatePost2) {
        let page = $1[0];
        return page;
      } else {
        return init();
      }
    })()), (var0) => {
      return new CreatePostMessage(var0);
    });
  } else if ($ instanceof Login) {
    return none3();
  } else if ($ instanceof Register) {
    return none3();
  } else if ($ instanceof Logout) {
    return none3();
  } else if ($ instanceof NotFound) {
    return none3();
  } else if ($ instanceof User) {
    return layout(model, view9(new Model7(model.shared_state.profile, model.current_user, new PostActionModel(model.reposted_posts, model.shared_state.shared_posts, model.reported_users, model.deleting_posts), model.shared_state.loading_posts)), (var0) => {
      return new UserProfileMessage(var0);
    });
  } else if ($ instanceof Activate) {
    return none3();
  } else if ($ instanceof Following) {
    return layout(model, view3(new Model2(model.followed_users, model.following_search)), (var0) => {
      return new FollowingMessage(var0);
    });
  } else if ($ instanceof Profile) {
    return layout(model, view6(new Model5(model.shared_state.profile, new PostActionModel(model.reposted_posts, model.shared_state.shared_posts, model.reported_users, model.deleting_posts), model.current_user, model.shared_state.loading_posts)), (var0) => {
      return new ProfileMessage(var0);
    });
  } else {
    return layout(model, view8(new Model6(model.current_user, model.reports)), (var0) => {
      return new ReportPageMessage(var0);
    });
  }
}
function view10(model) {
  if (model instanceof LoggedIn) {
    let model$1 = model[0];
    return view_logged_in(model$1);
  } else {
    let model$1 = model[0];
    return view_public(model$1);
  }
}
function set_error(model, error) {
  if (model instanceof LoggedIn) {
    let model$1 = model[0];
    return new LoggedIn(new LoggedInModel((() => {
      let _record = model$1.shared_state;
      return new SharedState(_record.profile, _record.pending_share, _record.shared_posts, _record.current_route, _record.current_page, _record.loading_posts, _record.page_model, new Some(error));
    })(), model$1.pending_repost, model$1.reposted_posts, model$1.followed_users, model$1.posts, model$1.home_pagination, model$1.current_user, model$1.show_report_modal, model$1.pending_report, model$1.reported_users, model$1.deleting_posts, model$1.reports, model$1.navbar_search, model$1.following_search));
  } else {
    let model$1 = model[0];
    return new Public(new PublicModel((() => {
      let _record = model$1.shared_state;
      return new SharedState(_record.profile, _record.pending_share, _record.shared_posts, _record.current_route, _record.current_page, _record.loading_posts, _record.page_model, new Some(error));
    })(), model$1.token));
  }
}
function clear_pending_search_user(search3, username) {
  return new UserSearchModel(search3.query, search3.results, search3.loading, search3.open, filter(search3.pending_usernames, (u) => {
    return u !== username;
  }), search3.request_id);
}
function map_both_searches(logged_in, updater) {
  return new LoggedInModel(logged_in.shared_state, logged_in.pending_repost, logged_in.reposted_posts, logged_in.followed_users, logged_in.posts, logged_in.home_pagination, logged_in.current_user, logged_in.show_report_modal, logged_in.pending_report, logged_in.reported_users, logged_in.deleting_posts, logged_in.reports, updater(logged_in.navbar_search), updater(logged_in.following_search));
}
function fetch_posts(page) {
  let url = "/v1/posts?page=" + to_string(page) + "&limit=" + to_string(default_page_size);
  let handler = expect_json(paginated_posts_decoder(), (var0) => {
    return new ServerReturnedPostList(var0);
  });
  return get3(url, handler);
}
function refresh_after_follow_change(logged_in) {
  let $ = logged_in.shared_state.current_route;
  if ($ instanceof Home) {
    return fetch_posts(1);
  } else if ($ instanceof Following) {
    let _pipe = fetch_followed_users();
    return map8(_pipe, (var0) => {
      return new FollowingMessage(var0);
    });
  } else {
    return none2();
  }
}
function update_search_follow_state(search3, username, is_following) {
  return new UserSearchModel(search3.query, map2(search3.results, (item) => {
    let $ = item.username === username;
    if ($) {
      return new UserSearchResult(item.id, item.username, is_following);
    } else {
      return item;
    }
  }), search3.loading, search3.open, filter(search3.pending_usernames, (u) => {
    return u !== username;
  }), search3.request_id);
}
function set_search_model(logged_in, target3, search3) {
  if (target3 instanceof NavbarSearch) {
    return new LoggedInModel(logged_in.shared_state, logged_in.pending_repost, logged_in.reposted_posts, logged_in.followed_users, logged_in.posts, logged_in.home_pagination, logged_in.current_user, logged_in.show_report_modal, logged_in.pending_report, logged_in.reported_users, logged_in.deleting_posts, logged_in.reports, search3, logged_in.following_search);
  } else {
    return new LoggedInModel(logged_in.shared_state, logged_in.pending_repost, logged_in.reposted_posts, logged_in.followed_users, logged_in.posts, logged_in.home_pagination, logged_in.current_user, logged_in.show_report_modal, logged_in.pending_report, logged_in.reported_users, logged_in.deleting_posts, logged_in.reports, logged_in.navbar_search, search3);
  }
}
function get_search_model(logged_in, target3) {
  if (target3 instanceof NavbarSearch) {
    return logged_in.navbar_search;
  } else {
    return logged_in.following_search;
  }
}
function search_users(target3, request_id, query) {
  let url = "/v1/users?q=" + percent_encode(query) + "&limit=10";
  let handler = expect_json(user_search_results_decoder(), (_capture) => {
    return new ServerReturnedUserSearch(target3, request_id, _capture);
  });
  return get3(url, handler);
}
function rsvp_error_to_string(err) {
  if (err instanceof BadBody) {
    return "bad body";
  } else if (err instanceof BadUrl) {
    let url = err[0];
    return "bad url: " + url;
  } else if (err instanceof HttpError) {
    let res = err[0];
    let $ = parse2(res.body, decode_error_response());
    if ($ instanceof Ok2) {
      let err$1 = $[0];
      return err$1;
    } else {
      return "failed decoding error";
    }
  } else if (err instanceof JsonError) {
    return "json error";
  } else if (err instanceof NetworkError2) {
    return "network error";
  } else {
    return "unhandled response";
  }
}
function fetch_profile(username, page) {
  let url = "/v1/users/" + username + "?page=" + to_string(page) + "&limit=" + to_string(default_page_size);
  let handler = expect_json(user_profile_decoder(), (var0) => {
    return new ServerReturnedUserProfile(var0);
  });
  return get3(url, handler);
}
function set_loading_posts(model, loading) {
  if (model instanceof LoggedIn) {
    let model$1 = model[0];
    return new LoggedIn(new LoggedInModel((() => {
      let _record = model$1.shared_state;
      return new SharedState(_record.profile, _record.pending_share, _record.shared_posts, _record.current_route, _record.current_page, loading, _record.page_model, _record.error);
    })(), model$1.pending_repost, model$1.reposted_posts, model$1.followed_users, model$1.posts, model$1.home_pagination, model$1.current_user, model$1.show_report_modal, model$1.pending_report, model$1.reported_users, model$1.deleting_posts, model$1.reports, model$1.navbar_search, model$1.following_search));
  } else {
    let model$1 = model[0];
    return new Public(new PublicModel((() => {
      let _record = model$1.shared_state;
      return new SharedState(_record.profile, _record.pending_share, _record.shared_posts, _record.current_route, _record.current_page, loading, _record.page_model, _record.error);
    })(), model$1.token));
  }
}
function report_user(reportee, reason) {
  let url = "/v1/reports";
  let body2 = object2(prepend(["reportee", string4(reportee)], prepend(["reason", string4(reason)], List$Empty$const)));
  let handler = expect_ok_response((var0) => {
    return new ServerCreatedReport(var0);
  });
  return post(url, body2, handler);
}
function copy_link(dispatch2, link) {
  let _pipe = writeText(link);
  let _pipe$1 = map_promise(_pipe, (var0) => {
    return new LinkCopied(var0);
  });
  tap(_pipe$1, dispatch2);
  return;
}
function handle_share_button(model, post_id, text4) {
  if (model instanceof LoggedIn) {
    let model$1 = model[0];
    return [
      new LoggedIn(new LoggedInModel((() => {
        let _record = model$1.shared_state;
        return new SharedState(_record.profile, new Some(post_id), _record.shared_posts, _record.current_route, _record.current_page, _record.loading_posts, _record.page_model, _record.error);
      })(), model$1.pending_repost, model$1.reposted_posts, model$1.followed_users, model$1.posts, model$1.home_pagination, model$1.current_user, model$1.show_report_modal, model$1.pending_report, model$1.reported_users, model$1.deleting_posts, model$1.reports, model$1.navbar_search, model$1.following_search)),
      from2((_capture) => {
        return copy_link(_capture, text4);
      })
    ];
  } else {
    let model$1 = model[0];
    return [
      new Public(new PublicModel((() => {
        let _record = model$1.shared_state;
        return new SharedState(_record.profile, new Some(post_id), _record.shared_posts, _record.current_route, _record.current_page, _record.loading_posts, _record.page_model, _record.error);
      })(), model$1.token)),
      from2((_capture) => {
        return copy_link(_capture, text4);
      })
    ];
  }
}
function set_user(model, user) {
  return new LoggedIn(new LoggedInModel(model.shared_state, Option$None$const, List$Empty$const, List$Empty$const, List$Empty$const, pagination_from_total(model.shared_state.current_page, default_page_size, 0), new Some(user), false, Option$None$const, List$Empty$const, List$Empty$const, List$Empty$const, empty_user_search(), empty_user_search()));
}
function fetch_reported_users() {
  let url = "/v1/me/reports";
  let decoder = field("reported_users", list2(string3), (reported_users) => {
    return success(reported_users);
  });
  let handler = expect_json(decoder, (var0) => {
    return new ServerReturnedReportedUsers(var0);
  });
  return get3(url, handler);
}
function delete_post(id2) {
  let url = "/v1/posts/" + id2;
  let handler = expect_ok_response((_capture) => {
    return new ServerDeletedPost(id2, _capture);
  });
  return delete$2(url, null$(), handler);
}
function handle_delete_post(model, id2) {
  if (model instanceof LoggedIn) {
    let model$1 = model[0];
    let $ = contains(model$1.deleting_posts, id2);
    if ($) {
      return [new LoggedIn(model$1), none2()];
    } else {
      return [
        new LoggedIn(new LoggedInModel(model$1.shared_state, model$1.pending_repost, model$1.reposted_posts, model$1.followed_users, model$1.posts, model$1.home_pagination, model$1.current_user, model$1.show_report_modal, model$1.pending_report, model$1.reported_users, prepend2(model$1.deleting_posts, id2), model$1.reports, model$1.navbar_search, model$1.following_search)),
        delete_post(id2)
      ];
    }
  } else {
    return [model, none2()];
  }
}
function unfollow_user_from_search(username) {
  let url = "/v1/users/" + percent_encode(username) + "/followers";
  let handler = expect_ok_response((_capture) => {
    return new ServerUnfollowedFromSearch(username, _capture);
  });
  return delete$2(url, null$(), handler);
}
function follow_user_from_search(username) {
  let url = "/v1/users/" + percent_encode(username) + "/followers";
  let handler = expect_ok_response((_capture) => {
    return new ServerFollowedFromSearch(username, _capture);
  });
  return post(url, null$(), handler);
}
function schedule_search_debounce(target3, request_id, query) {
  return from2((dispatch2) => {
    return delay(250, () => {
      return dispatch2(new UserSearchDebounceElapsed(target3, request_id, query));
    });
  });
}
function handle_user_search_message(model, target3, msg) {
  if (model instanceof LoggedIn) {
    let logged_in = model[0];
    let current = get_search_model(logged_in, target3);
    if (msg instanceof UserTypedSearch) {
      let value3 = msg[0];
      let next_id = current.request_id + 1;
      let trimmed = trim(value3);
      if (trimmed === "") {
        let next_search = new UserSearchModel(value3, List$Empty$const, false, false, current.pending_usernames, next_id);
        return [
          new LoggedIn(set_search_model(logged_in, target3, next_search)),
          none2()
        ];
      } else {
        let next_search = new UserSearchModel(value3, current.results, true, true, current.pending_usernames, next_id);
        return [
          new LoggedIn(set_search_model(logged_in, target3, next_search)),
          schedule_search_debounce(target3, next_id, trimmed)
        ];
      }
    } else if (msg instanceof UserFocusedSearch) {
      let open2 = trim(current.query) !== "";
      let next_search = new UserSearchModel(current.query, current.results, current.loading, open2, current.pending_usernames, current.request_id);
      return [
        new LoggedIn(set_search_model(logged_in, target3, next_search)),
        none2()
      ];
    } else if (msg instanceof UserClosedSearch) {
      let next_search = new UserSearchModel(current.query, current.results, current.loading, false, current.pending_usernames, current.request_id);
      return [
        new LoggedIn(set_search_model(logged_in, target3, next_search)),
        none2()
      ];
    } else if (msg instanceof UserClearedSearch) {
      let next_search = new UserSearchModel("", List$Empty$const, false, false, current.pending_usernames, current.request_id + 1);
      return [
        new LoggedIn(set_search_model(logged_in, target3, next_search)),
        none2()
      ];
    } else if (msg instanceof UserClickedSearchFollow) {
      let username = msg[0];
      let $ = contains(current.pending_usernames, username);
      if ($) {
        return [new LoggedIn(logged_in), none2()];
      } else {
        return [
          new LoggedIn(map_both_searches(logged_in, (search3) => {
            return new UserSearchModel(search3.query, search3.results, search3.loading, search3.open, prepend2(search3.pending_usernames, username), search3.request_id);
          })),
          follow_user_from_search(username)
        ];
      }
    } else {
      let username = msg[0];
      let $ = contains(current.pending_usernames, username);
      if ($) {
        return [new LoggedIn(logged_in), none2()];
      } else {
        return [
          new LoggedIn(map_both_searches(logged_in, (search3) => {
            return new UserSearchModel(search3.query, search3.results, search3.loading, search3.open, prepend2(search3.pending_usernames, username), search3.request_id);
          })),
          unfollow_user_from_search(username)
        ];
      }
    }
  } else {
    return [model, none2()];
  }
}
function set_route(model, route) {
  if (model instanceof LoggedIn) {
    let model$1 = model[0];
    return new LoggedIn(new LoggedInModel((() => {
      let _record = model$1.shared_state;
      return new SharedState(_record.profile, _record.pending_share, _record.shared_posts, route, _record.current_page, _record.loading_posts, _record.page_model, _record.error);
    })(), model$1.pending_repost, model$1.reposted_posts, model$1.followed_users, model$1.posts, model$1.home_pagination, model$1.current_user, model$1.show_report_modal, model$1.pending_report, model$1.reported_users, model$1.deleting_posts, model$1.reports, model$1.navbar_search, model$1.following_search));
  } else {
    let model$1 = model[0];
    return new Public(new PublicModel((() => {
      let _record = model$1.shared_state;
      return new SharedState(_record.profile, _record.pending_share, _record.shared_posts, route, _record.current_page, _record.loading_posts, _record.page_model, _record.error);
    })(), model$1.token));
  }
}
function empty_state() {
  let empty_shared_state = new SharedState(Option$None$const, Option$None$const, List$Empty$const, Route$Login$const, 1, false, init2(Route$Login$const), Option$None$const);
  return new Public(new PublicModel(empty_shared_state, Option$None$const));
}
function update_create_post_page(model, updater) {
  if (model instanceof LoggedIn) {
    let logged_in = model[0];
    let _block;
    let $ = logged_in.shared_state.page_model;
    if ($ instanceof CreatePost2) {
      let page = $[0];
      _block = page;
    } else {
      _block = init();
    }
    let current_page = _block;
    let $1 = updater(current_page);
    let next_page = $1[0];
    let eff = $1[1];
    return [
      new LoggedIn(new LoggedInModel((() => {
        let _record = logged_in.shared_state;
        return new SharedState(_record.profile, _record.pending_share, _record.shared_posts, _record.current_route, _record.current_page, _record.loading_posts, new CreatePost2(next_page), _record.error);
      })(), logged_in.pending_repost, logged_in.reposted_posts, logged_in.followed_users, logged_in.posts, logged_in.home_pagination, logged_in.current_user, logged_in.show_report_modal, logged_in.pending_report, logged_in.reported_users, logged_in.deleting_posts, logged_in.reports, logged_in.navbar_search, logged_in.following_search)),
      eff
    ];
  } else {
    return [model, none2()];
  }
}
function logout() {
  let url = "/v1/tokens";
  let handler = expect_ok_response((var0) => {
    return new ServerLoggedOutUser(var0);
  });
  let body2 = null$();
  return delete$2(url, body2, handler);
}
function update2(model, message2) {
  if (message2 instanceof NavbarMessage) {
    let message$1 = message2[0];
    if (message$1 instanceof UserClickedLogin) {
      return [set_route(model, Route$Login$const), none2()];
    } else if (message$1 instanceof UserClickedRegister) {
      return [set_route(model, Route$Register$const), none2()];
    } else if (message$1 instanceof UserClickedCreatePost) {
      if (model instanceof LoggedIn) {
        let logged_in = model[0];
        return [
          new LoggedIn(new LoggedInModel((() => {
            let _record = logged_in.shared_state;
            return new SharedState(_record.profile, _record.pending_share, _record.shared_posts, Route$CreatePost$const, _record.current_page, _record.loading_posts, new CreatePost2(init()), _record.error);
          })(), logged_in.pending_repost, logged_in.reposted_posts, logged_in.followed_users, logged_in.posts, logged_in.home_pagination, logged_in.current_user, logged_in.show_report_modal, logged_in.pending_report, logged_in.reported_users, logged_in.deleting_posts, logged_in.reports, logged_in.navbar_search, logged_in.following_search)),
          none2()
        ];
      } else {
        return [set_route(model, Route$CreatePost$const), none2()];
      }
    } else if (message$1 instanceof UserClickedLogout) {
      return [model, logout()];
    } else {
      let search_msg = message$1[0];
      return handle_user_search_message(model, SearchTarget$NavbarSearch$const, search_msg);
    }
  } else if (message2 instanceof ReportMessage) {
    let msg = message2[0];
    if (msg instanceof UserClickedCancel) {
      if (model instanceof LoggedIn) {
        let model$1 = model[0];
        return [
          new LoggedIn(new LoggedInModel(model$1.shared_state, model$1.pending_repost, model$1.reposted_posts, model$1.followed_users, model$1.posts, model$1.home_pagination, model$1.current_user, model$1.show_report_modal, Option$None$const, model$1.reported_users, model$1.deleting_posts, model$1.reports, model$1.navbar_search, model$1.following_search)),
          none2()
        ];
      } else {
        return [model, none2()];
      }
    } else {
      let res = msg[0];
      if (res instanceof Ok2) {
        let report = res[0];
        if (model instanceof LoggedIn) {
          let model$1 = model[0];
          return [
            new LoggedIn(new LoggedInModel(model$1.shared_state, model$1.pending_repost, model$1.reposted_posts, model$1.followed_users, model$1.posts, model$1.home_pagination, model$1.current_user, false, model$1.pending_report, model$1.reported_users, model$1.deleting_posts, model$1.reports, model$1.navbar_search, model$1.following_search)),
            report_user(report.reportee, report.reason)
          ];
        } else {
          return [model, none2()];
        }
      } else {
        if (model instanceof LoggedIn) {
          return [
            set_error(model, "failed submitting report form"),
            none2()
          ];
        } else {
          return [model, none2()];
        }
      }
    }
  } else if (message2 instanceof HomeMessage) {
    let msg = message2[0];
    if (msg instanceof PostActionMessage) {
      let $ = msg[0];
      if ($ instanceof UserClickedShareButton) {
        let post_id = $.post_id;
        let text4 = $.text;
        return handle_share_button(model, post_id, text4);
      } else if ($ instanceof UserClickedRepostButton) {
        let post2 = $.post;
        if (model instanceof LoggedIn) {
          let model$1 = model[0];
          return [
            new LoggedIn(new LoggedInModel(model$1.shared_state, new Some(to_string(post2.id)), model$1.reposted_posts, model$1.followed_users, model$1.posts, model$1.home_pagination, model$1.current_user, model$1.show_report_modal, model$1.pending_report, model$1.reported_users, model$1.deleting_posts, model$1.reports, model$1.navbar_search, model$1.following_search)),
            (() => {
              let _pipe = repost(post2);
              return map8(_pipe, (var0) => {
                return new CreatePostMessage(var0);
              });
            })()
          ];
        } else {
          return [model, none2()];
        }
      } else if ($ instanceof UserClickedReportButton) {
        let username = $.username;
        if (model instanceof LoggedIn) {
          let model$1 = model[0];
          return [
            new LoggedIn(new LoggedInModel(model$1.shared_state, model$1.pending_repost, model$1.reposted_posts, model$1.followed_users, model$1.posts, model$1.home_pagination, model$1.current_user, true, new Some(username), model$1.reported_users, model$1.deleting_posts, model$1.reports, model$1.navbar_search, model$1.following_search)),
            none2()
          ];
        } else {
          return [model, none2()];
        }
      } else {
        let id2 = $.id;
        return handle_delete_post(model, id2);
      }
    } else {
      let page = msg[0];
      if (model instanceof LoggedIn) {
        let logged_in = model[0];
        let next_page = max(page, 1);
        update_page_query(next_page);
        scroll_to_top();
        return [
          new LoggedIn(new LoggedInModel((() => {
            let _record = logged_in.shared_state;
            return new SharedState(_record.profile, _record.pending_share, _record.shared_posts, _record.current_route, next_page, true, _record.page_model, _record.error);
          })(), logged_in.pending_repost, logged_in.reposted_posts, logged_in.followed_users, logged_in.posts, logged_in.home_pagination, logged_in.current_user, logged_in.show_report_modal, logged_in.pending_report, logged_in.reported_users, logged_in.deleting_posts, logged_in.reports, logged_in.navbar_search, logged_in.following_search)),
          fetch_posts(next_page)
        ];
      } else {
        return [model, none2()];
      }
    }
  } else if (message2 instanceof LoginMessage) {
    let message$1 = message2[0];
    if (message$1 instanceof UserSubmittedLoginForm) {
      let result = message$1.result;
      if (result instanceof Ok2) {
        let login = result[0];
        if (model instanceof LoggedIn) {
          return [model, none2()];
        } else {
          return [
            model,
            (() => {
              let _pipe = do_login(login);
              return map8(_pipe, (var0) => {
                return new LoginMessage(var0);
              });
            })()
          ];
        }
      } else {
        let form2 = result[0];
        if (model instanceof LoggedIn) {
          return [model, none2()];
        } else {
          let model$1 = model[0];
          return [
            new Public(new PublicModel((() => {
              let _record = model$1.shared_state;
              return new SharedState(_record.profile, _record.pending_share, _record.shared_posts, _record.current_route, _record.current_page, _record.loading_posts, new Login3(new Model4(form2, Option$None$const)), _record.error);
            })(), model$1.token)),
            none2()
          ];
        }
      }
    } else {
      let res = message$1[0];
      if (res instanceof Ok2) {
        let login_info = res[0];
        if (model instanceof LoggedIn) {
          return [model, none2()];
        } else {
          let model$1 = model[0];
          update_page_query(1);
          return [
            (() => {
              let _pipe = set_user(model$1, login_info.user);
              let _pipe$1 = set_route(_pipe, Route$Home$const);
              return set_loading_posts(_pipe$1, true);
            })(),
            fetch_posts(1)
          ];
        }
      } else {
        let err = res[0];
        if (model instanceof LoggedIn) {
          return [model, none2()];
        } else {
          let model$1 = model[0];
          return [
            new Public(new PublicModel((() => {
              let _record = model$1.shared_state;
              return new SharedState(_record.profile, _record.pending_share, _record.shared_posts, Route$Login$const, _record.current_page, _record.loading_posts, new Login3(new Model4(login_form(), new Some(rsvp_error_to_string(err)))), _record.error);
            })(), model$1.token)),
            none2()
          ];
        }
      }
    }
  } else if (message2 instanceof RegisterMessage) {
    let message$1 = message2[0];
    if (message$1 instanceof UserSubmittedRegisterForm) {
      let result = message$1.result;
      if (result instanceof Ok2) {
        let form2 = result[0];
        return [
          model,
          (() => {
            let _pipe = register(form2);
            return map8(_pipe, (var0) => {
              return new RegisterMessage(var0);
            });
          })()
        ];
      } else {
        let form2 = result[0];
        if (model instanceof LoggedIn) {
          return [model, none2()];
        } else {
          let model$1 = model[0];
          return [
            new Public(new PublicModel((() => {
              let _record = model$1.shared_state;
              return new SharedState(_record.profile, _record.pending_share, _record.shared_posts, Route$Register$const, _record.current_page, _record.loading_posts, new Register2(new FormPage2(form2)), _record.error);
            })(), model$1.token)),
            none2()
          ];
        }
      }
    } else {
      let res = message$1[0];
      if (res instanceof Ok2) {
        return [model, none2()];
      } else {
        if (model instanceof LoggedIn) {
          return [model, none2()];
        } else {
          return [set_error(model, "failed registering user"), none2()];
        }
      }
    }
  } else if (message2 instanceof CreatePostMessage) {
    let message$1 = message2[0];
    if (message$1 instanceof UserClickedRepost) {
      let post2 = message$1.post;
      if (model instanceof LoggedIn) {
        let model$1 = model[0];
        return [
          new LoggedIn(new LoggedInModel(model$1.shared_state, new Some(to_string(post2.id)), model$1.reposted_posts, model$1.followed_users, model$1.posts, model$1.home_pagination, model$1.current_user, model$1.show_report_modal, model$1.pending_report, model$1.reported_users, model$1.deleting_posts, model$1.reports, model$1.navbar_search, model$1.following_search)),
          (() => {
            let _pipe = repost(post2);
            return map8(_pipe, (var0) => {
              return new CreatePostMessage(var0);
            });
          })()
        ];
      } else {
        return [model, none2()];
      }
    } else if (message$1 instanceof ServerSavedRepost) {
      let res = message$1[0];
      if (res instanceof Ok2) {
        if (model instanceof LoggedIn) {
          let model$1 = model[0];
          return [
            new LoggedIn(new LoggedInModel(model$1.shared_state, Option$None$const, (() => {
              let $ = model$1.pending_repost;
              if ($ instanceof Some) {
                let post_id = $[0];
                return prepend2(model$1.reposted_posts, post_id);
              } else {
                return model$1.reposted_posts;
              }
            })(), model$1.followed_users, model$1.posts, model$1.home_pagination, model$1.current_user, model$1.show_report_modal, model$1.pending_report, model$1.reported_users, model$1.deleting_posts, model$1.reports, model$1.navbar_search, model$1.following_search)),
            none2()
          ];
        } else {
          return [model, none2()];
        }
      } else {
        if (model instanceof LoggedIn) {
          return [set_error(model, "failed reposting post"), none2()];
        } else {
          return [model, none2()];
        }
      }
    } else if (message$1 instanceof ServerSavedPost) {
      let res = message$1[0];
      if (res instanceof Ok2) {
        if (model instanceof LoggedIn) {
          let logged_in = model[0];
          let $ = logged_in.shared_state.page_model;
          if ($ instanceof CreatePost2) {
            let $1 = $[0].selected_image;
            if ($1 instanceof Some) {
              let img2 = $1[0];
              revoke_object_url(img2.preview_url);
            } else {}
          } else {}
          update_page_query(1);
          return [
            new LoggedIn(new LoggedInModel((() => {
              let _record = logged_in.shared_state;
              return new SharedState(_record.profile, _record.pending_share, _record.shared_posts, Route$Home$const, 1, true, new CreatePost2(init()), _record.error);
            })(), logged_in.pending_repost, logged_in.reposted_posts, logged_in.followed_users, logged_in.posts, logged_in.home_pagination, logged_in.current_user, logged_in.show_report_modal, logged_in.pending_report, logged_in.reported_users, logged_in.deleting_posts, logged_in.reports, logged_in.navbar_search, logged_in.following_search)),
            fetch_posts(1)
          ];
        } else {
          return [model, none2()];
        }
      } else {
        let err = res[0];
        return update_create_post_page(model, (page) => {
          return [
            new FormPage(page.title_input, page.body_input, page.selected_image, page.image_error, new Some(err), false, page.preview_state, page.previewed_url),
            none2()
          ];
        });
      }
    } else if (message$1 instanceof UserTypedTitle) {
      let value3 = message$1[0];
      return update_create_post_page(model, (page) => {
        return [
          new FormPage(value3, page.body_input, page.selected_image, page.image_error, Option$None$const, page.submitting, page.preview_state, page.previewed_url),
          none2()
        ];
      });
    } else if (message$1 instanceof UserTypedBody) {
      let value3 = message$1[0];
      return update_create_post_page(model, (page) => {
        let next_url = extract_first_url(value3);
        let _block;
        let $1 = isEqual(next_url, page.previewed_url);
        if ($1) {
          _block = [page.preview_state, page.previewed_url];
        } else {
          _block = [PreviewState$Idle$const, Option$None$const];
        }
        let $ = _block;
        let preview_state = $[0];
        let previewed_url = $[1];
        return [
          new FormPage(page.title_input, value3, page.selected_image, page.image_error, Option$None$const, page.submitting, preview_state, previewed_url),
          none2()
        ];
      });
    } else if (message$1 instanceof UserSelectedImage) {
      let res = message$1[0];
      return update_create_post_page(model, (page) => {
        let $ = page.selected_image;
        if ($ instanceof Some) {
          let old = $[0];
          revoke_object_url(old.preview_url);
        } else {}
        if (res instanceof Ok2) {
          let file = res[0][0];
          let name2 = res[0][1];
          let mime_type = res[0][2];
          let size3 = res[0][3];
          let preview_url = res[0][4];
          let $1 = is_supported_image_file(name2, mime_type);
          if ($1) {
            let $2 = size3 > post_image_max_bytes;
            if ($2) {
              revoke_object_url(preview_url);
              clear_file_input(image_input_id);
              return [
                new FormPage(page.title_input, page.body_input, Option$None$const, new Some("Image must be 30 MB or smaller."), page.form_error, page.submitting, page.preview_state, page.previewed_url),
                none2()
              ];
            } else {
              return [
                new FormPage(page.title_input, page.body_input, new Some(new SelectedImage(file, name2, preview_url)), Option$None$const, Option$None$const, page.submitting, page.preview_state, page.previewed_url),
                none2()
              ];
            }
          } else {
            revoke_object_url(preview_url);
            clear_file_input(image_input_id);
            return [
              new FormPage(page.title_input, page.body_input, Option$None$const, new Some("Only JPG, PNG, and WebP images are supported."), page.form_error, page.submitting, page.preview_state, page.previewed_url),
              none2()
            ];
          }
        } else {
          return [
            new FormPage(page.title_input, page.body_input, Option$None$const, Option$None$const, page.form_error, page.submitting, page.preview_state, page.previewed_url),
            none2()
          ];
        }
      });
    } else if (message$1 instanceof UserRemovedImage) {
      return update_create_post_page(model, (page) => {
        let $ = page.selected_image;
        if ($ instanceof Some) {
          let old = $[0];
          revoke_object_url(old.preview_url);
        } else {}
        clear_file_input(image_input_id);
        return [
          new FormPage(page.title_input, page.body_input, Option$None$const, Option$None$const, page.form_error, page.submitting, page.preview_state, page.previewed_url),
          none2()
        ];
      });
    } else if (message$1 instanceof UserRequestedPreview) {
      return update_create_post_page(model, (page) => {
        let $ = extract_first_url(page.body_input);
        if ($ instanceof Some) {
          let url = $[0];
          if (!isEqual(page.previewed_url, new Some(url))) {
            return [
              new FormPage(page.title_input, page.body_input, page.selected_image, page.image_error, page.form_error, page.submitting, PreviewState$Loading$const, new Some(url)),
              (() => {
                let _pipe = fetch_preview(url);
                return map8(_pipe, (var0) => {
                  return new CreatePostMessage(var0);
                });
              })()
            ];
          } else {
            return [page, none2()];
          }
        } else {
          return [page, none2()];
        }
      });
    } else if (message$1 instanceof ServerReturnedPreview) {
      let res = message$1[0];
      return update_create_post_page(model, (page) => {
        let _block;
        if (res instanceof Ok2) {
          let preview = res[0];
          _block = new Loaded(preview);
        } else {
          _block = new Failed("Couldn't load preview — you can still post this link.");
        }
        let preview_state = _block;
        return [
          new FormPage(page.title_input, page.body_input, page.selected_image, page.image_error, page.form_error, page.submitting, preview_state, page.previewed_url),
          none2()
        ];
      });
    } else {
      return update_create_post_page(model, (page) => {
        let has_content = trim(page.body_input) !== "" || is_some(page.selected_image);
        let $ = page.submitting;
        if ($) {
          return [page, none2()];
        } else if (has_content) {
          return [
            new FormPage(page.title_input, page.body_input, page.selected_image, page.image_error, Option$None$const, true, page.preview_state, page.previewed_url),
            (() => {
              let _pipe = save_post(page.title_input, page.body_input, page.selected_image);
              return map8(_pipe, (var0) => {
                return new CreatePostMessage(var0);
              });
            })()
          ];
        } else {
          return [
            new FormPage(page.title_input, page.body_input, page.selected_image, page.image_error, new Some("Please enter a post body or attach an image."), page.submitting, page.preview_state, page.previewed_url),
            none2()
          ];
        }
      });
    }
  } else if (message2 instanceof UserProfileMessage) {
    let msg = message2[0];
    if (msg instanceof UserClickedFollow) {
      let username = msg[0];
      if (model instanceof LoggedIn) {
        let model$1 = model[0];
        return [
          new LoggedIn(new LoggedInModel(model$1.shared_state, model$1.pending_repost, model$1.reposted_posts, prepend2(model$1.followed_users, username), model$1.posts, model$1.home_pagination, model$1.current_user, model$1.show_report_modal, model$1.pending_report, model$1.reported_users, model$1.deleting_posts, model$1.reports, model$1.navbar_search, model$1.following_search)),
          (() => {
            let _pipe = follow_user(username);
            return map8(_pipe, (var0) => {
              return new UserProfileMessage(var0);
            });
          })()
        ];
      } else {
        return [model, none2()];
      }
    } else if (msg instanceof UserClickedUnfollow) {
      let username = msg[0];
      return [
        model,
        (() => {
          let _pipe = unfollow_user(username);
          return map8(_pipe, (var0) => {
            return new UserProfileMessage(var0);
          });
        })()
      ];
    } else if (msg instanceof UserClickedPage3) {
      let page = msg[0];
      let next_page = max(page, 1);
      if (model instanceof LoggedIn) {
        let logged_in = model[0];
        let $ = logged_in.shared_state.current_route;
        if ($ instanceof User) {
          let username = $.username;
          update_page_query(next_page);
          scroll_to_top();
          return [
            new LoggedIn(new LoggedInModel((() => {
              let _record = logged_in.shared_state;
              return new SharedState(_record.profile, _record.pending_share, _record.shared_posts, _record.current_route, next_page, true, _record.page_model, _record.error);
            })(), logged_in.pending_repost, logged_in.reposted_posts, logged_in.followed_users, logged_in.posts, logged_in.home_pagination, logged_in.current_user, logged_in.show_report_modal, logged_in.pending_report, logged_in.reported_users, logged_in.deleting_posts, logged_in.reports, logged_in.navbar_search, logged_in.following_search)),
            fetch_profile(username, next_page)
          ];
        } else {
          return [model, none2()];
        }
      } else {
        let public$ = model[0];
        let $ = public$.shared_state.current_route;
        if ($ instanceof User) {
          let username = $.username;
          update_page_query(next_page);
          scroll_to_top();
          return [
            new Public(new PublicModel((() => {
              let _record = public$.shared_state;
              return new SharedState(_record.profile, _record.pending_share, _record.shared_posts, _record.current_route, next_page, true, _record.page_model, _record.error);
            })(), public$.token)),
            fetch_profile(username, next_page)
          ];
        } else {
          return [model, none2()];
        }
      }
    } else if (msg instanceof PostActionMessage3) {
      let msg$1 = msg[0];
      if (msg$1 instanceof UserClickedShareButton) {
        let post_id = msg$1.post_id;
        let text4 = msg$1.text;
        return handle_share_button(model, post_id, text4);
      } else if (msg$1 instanceof UserClickedRepostButton) {
        let post2 = msg$1.post;
        if (model instanceof LoggedIn) {
          let model$1 = model[0];
          return [
            new LoggedIn(new LoggedInModel(model$1.shared_state, new Some(to_string(post2.id)), model$1.reposted_posts, model$1.followed_users, model$1.posts, model$1.home_pagination, model$1.current_user, model$1.show_report_modal, model$1.pending_report, model$1.reported_users, model$1.deleting_posts, model$1.reports, model$1.navbar_search, model$1.following_search)),
            (() => {
              let _pipe = repost(post2);
              return map8(_pipe, (var0) => {
                return new CreatePostMessage(var0);
              });
            })()
          ];
        } else {
          return [model, none2()];
        }
      } else if (msg$1 instanceof UserClickedReportButton) {
        let username = msg$1.username;
        if (model instanceof LoggedIn) {
          let model$1 = model[0];
          return [
            new LoggedIn(new LoggedInModel(model$1.shared_state, model$1.pending_repost, model$1.reposted_posts, model$1.followed_users, model$1.posts, model$1.home_pagination, model$1.current_user, true, new Some(username), model$1.reported_users, model$1.deleting_posts, model$1.reports, model$1.navbar_search, model$1.following_search)),
            none2()
          ];
        } else {
          return [model, none2()];
        }
      } else {
        let id2 = msg$1.id;
        return handle_delete_post(model, id2);
      }
    } else if (msg instanceof ServerCreatedFollower) {
      let res = msg[0];
      if (res instanceof Ok2) {
        return [model, none2()];
      } else {
        if (model instanceof LoggedIn) {
          return [set_error(model, "failed following user"), none2()];
        } else {
          return [model, none2()];
        }
      }
    } else {
      let res = msg[0];
      if (res instanceof Ok2) {
        return [model, none2()];
      } else {
        if (model instanceof LoggedIn) {
          return [set_error(model, "failed unfollowing user"), none2()];
        } else {
          return [model, none2()];
        }
      }
    }
  } else if (message2 instanceof ActivateMessage) {
    let msg = message2[0];
    if (msg instanceof UserClickedActivateButton) {
      let token = msg.token;
      return [
        model,
        (() => {
          let _pipe = activate_user(token);
          return map8(_pipe, (var0) => {
            return new ActivateMessage(var0);
          });
        })()
      ];
    } else {
      let res = msg[0];
      if (res instanceof Ok2) {
        if (model instanceof LoggedIn) {
          return [model, none2()];
        } else {
          let model$1 = model[0];
          return [
            new Public(new PublicModel(model$1.shared_state, Option$None$const)),
            none2()
          ];
        }
      } else {
        if (model instanceof LoggedIn) {
          return [model, none2()];
        } else {
          let model$1 = model[0];
          return [
            (() => {
              let _pipe = new Public(new PublicModel(model$1.shared_state, Option$None$const));
              return set_error(_pipe, "failed activating user");
            })(),
            none2()
          ];
        }
      }
    }
  } else if (message2 instanceof FollowingMessage) {
    let msg = message2[0];
    if (msg instanceof UserClickedUnfollowButton) {
      let username = msg.username;
      if (model instanceof LoggedIn) {
        let model$1 = model[0];
        return [
          new LoggedIn((() => {
            let _record = map_both_searches(model$1, (search3) => {
              return update_search_follow_state(search3, username, false);
            });
            return new LoggedInModel(_record.shared_state, _record.pending_repost, _record.reposted_posts, filter(model$1.followed_users, (user) => {
              return user !== username;
            }), _record.posts, _record.home_pagination, _record.current_user, _record.show_report_modal, _record.pending_report, _record.reported_users, _record.deleting_posts, _record.reports, _record.navbar_search, _record.following_search);
          })()),
          (() => {
            let _pipe = unfollow_user(username);
            return map8(_pipe, (var0) => {
              return new UserProfileMessage(var0);
            });
          })()
        ];
      } else {
        return [model, none2()];
      }
    } else if (msg instanceof ServerReturnedFollowedUsers) {
      let res = msg[0];
      if (res instanceof Ok2) {
        let followed_users = res[0];
        if (model instanceof LoggedIn) {
          let model$1 = model[0];
          return [
            new LoggedIn(new LoggedInModel(model$1.shared_state, model$1.pending_repost, model$1.reposted_posts, followed_users, model$1.posts, model$1.home_pagination, model$1.current_user, model$1.show_report_modal, model$1.pending_report, model$1.reported_users, model$1.deleting_posts, model$1.reports, model$1.navbar_search, model$1.following_search)),
            none2()
          ];
        } else {
          return [model, none2()];
        }
      } else {
        if (model instanceof LoggedIn) {
          return [
            set_error(model, "failed getting followed users"),
            none2()
          ];
        } else {
          return [model, none2()];
        }
      }
    } else {
      let search_msg = msg[0];
      return handle_user_search_message(model, SearchTarget$FollowingSearch$const, search_msg);
    }
  } else if (message2 instanceof ProfileMessage) {
    let msg = message2[0];
    if (msg instanceof PostActionMessage2) {
      let msg$1 = msg[0];
      if (msg$1 instanceof UserClickedShareButton) {
        let post_id = msg$1.post_id;
        let text4 = msg$1.text;
        return handle_share_button(model, post_id, text4);
      } else if (msg$1 instanceof UserClickedRepostButton) {
        return [model, none2()];
      } else if (msg$1 instanceof UserClickedReportButton) {
        return [model, none2()];
      } else {
        let id2 = msg$1.id;
        return handle_delete_post(model, id2);
      }
    } else if (msg instanceof UserClickedPage2) {
      let page = msg[0];
      if (model instanceof LoggedIn) {
        let logged_in = model[0];
        let next_page = max(page, 1);
        update_page_query(next_page);
        scroll_to_top();
        return [
          new LoggedIn(new LoggedInModel((() => {
            let _record = logged_in.shared_state;
            return new SharedState(_record.profile, _record.pending_share, _record.shared_posts, _record.current_route, next_page, true, _record.page_model, _record.error);
          })(), logged_in.pending_repost, logged_in.reposted_posts, logged_in.followed_users, logged_in.posts, logged_in.home_pagination, logged_in.current_user, logged_in.show_report_modal, logged_in.pending_report, logged_in.reported_users, logged_in.deleting_posts, logged_in.reports, logged_in.navbar_search, logged_in.following_search)),
          (() => {
            let _pipe = fetch_auth_user_profile(next_page);
            return map8(_pipe, (var0) => {
              return new ProfileMessage(var0);
            });
          })()
        ];
      } else {
        return [model, none2()];
      }
    } else {
      let res = msg[0];
      if (res instanceof Ok2) {
        let profile = res[0];
        if (model instanceof LoggedIn) {
          let model$1 = model[0];
          return [
            new LoggedIn(new LoggedInModel((() => {
              let _record = model$1.shared_state;
              return new SharedState(new Some(profile), _record.pending_share, _record.shared_posts, _record.current_route, profile.pagination.page, false, _record.page_model, _record.error);
            })(), model$1.pending_repost, model$1.reposted_posts, model$1.followed_users, model$1.posts, model$1.home_pagination, model$1.current_user, model$1.show_report_modal, model$1.pending_report, model$1.reported_users, model$1.deleting_posts, model$1.reports, model$1.navbar_search, model$1.following_search)),
            none2()
          ];
        } else {
          return [model, none2()];
        }
      } else {
        if (model instanceof LoggedIn) {
          return [
            (() => {
              let _pipe = set_loading_posts(model, false);
              return set_error(_pipe, "failed getting auth user profile");
            })(),
            none2()
          ];
        } else {
          return [model, none2()];
        }
      }
    }
  } else if (message2 instanceof ReportPageMessage) {
    let msg = message2[0];
    if (msg instanceof UserClickedMuteButton) {
      let username = msg.username;
      if (model instanceof LoggedIn) {
        let model$1 = model[0];
        return [
          new LoggedIn(new LoggedInModel(model$1.shared_state, model$1.pending_repost, model$1.reposted_posts, model$1.followed_users, model$1.posts, model$1.home_pagination, model$1.current_user, model$1.show_report_modal, model$1.pending_report, filter(model$1.reported_users, (user) => {
            return user !== username;
          }), model$1.deleting_posts, model$1.reports, model$1.navbar_search, model$1.following_search)),
          (() => {
            let _pipe = mute_user(username);
            return map8(_pipe, (var0) => {
              return new ReportPageMessage(var0);
            });
          })()
        ];
      } else {
        return [model, none2()];
      }
    } else if (msg instanceof UserClickedBanButton) {
      let username = msg.username;
      if (model instanceof LoggedIn) {
        let model$1 = model[0];
        return [
          new LoggedIn(new LoggedInModel(model$1.shared_state, model$1.pending_repost, model$1.reposted_posts, model$1.followed_users, model$1.posts, model$1.home_pagination, model$1.current_user, model$1.show_report_modal, model$1.pending_report, filter(model$1.reported_users, (user) => {
            return user !== username;
          }), model$1.deleting_posts, model$1.reports, model$1.navbar_search, model$1.following_search)),
          (() => {
            let _pipe = ban_user(username);
            return map8(_pipe, (var0) => {
              return new ReportPageMessage(var0);
            });
          })()
        ];
      } else {
        return [model, none2()];
      }
    } else if (msg instanceof UserClickedDismissButton) {
      let report_id = msg.report_id;
      if (model instanceof LoggedIn) {
        return [
          model,
          (() => {
            let _pipe = dismiss_report(report_id);
            return map8(_pipe, (var0) => {
              return new ReportPageMessage(var0);
            });
          })()
        ];
      } else {
        return [model, none2()];
      }
    } else if (msg instanceof ServerReturnedPendingReports) {
      let res = msg[0];
      if (res instanceof Ok2) {
        let reports = res[0];
        echo2(reports, undefined, "src/client.gleam", 1546);
        if (model instanceof LoggedIn) {
          let model$1 = model[0];
          return [
            new LoggedIn(new LoggedInModel(model$1.shared_state, model$1.pending_repost, model$1.reposted_posts, model$1.followed_users, model$1.posts, model$1.home_pagination, model$1.current_user, model$1.show_report_modal, model$1.pending_report, model$1.reported_users, model$1.deleting_posts, reports, model$1.navbar_search, model$1.following_search)),
            none2()
          ];
        } else {
          return [model, none2()];
        }
      } else {
        let err = res[0];
        return [set_error(model, rsvp_error_to_string(err)), none2()];
      }
    } else if (msg instanceof ServerBannedUser) {
      let res = msg[0];
      if (res instanceof Ok2) {
        return [
          model,
          (() => {
            let _pipe = fetch_pending_reports();
            return map8(_pipe, (var0) => {
              return new ReportPageMessage(var0);
            });
          })()
        ];
      } else {
        let err = res[0];
        return [set_error(model, rsvp_error_to_string(err)), none2()];
      }
    } else if (msg instanceof ServerMutedUser) {
      let res = msg[0];
      if (res instanceof Ok2) {
        return [
          model,
          (() => {
            let _pipe = fetch_pending_reports();
            return map8(_pipe, (var0) => {
              return new ReportPageMessage(var0);
            });
          })()
        ];
      } else {
        let err = res[0];
        return [set_error(model, rsvp_error_to_string(err)), none2()];
      }
    } else {
      let res = msg[0];
      if (res instanceof Ok2) {
        return [
          model,
          (() => {
            let _pipe = fetch_pending_reports();
            return map8(_pipe, (var0) => {
              return new ReportPageMessage(var0);
            });
          })()
        ];
      } else {
        let err = res[0];
        return [set_error(model, rsvp_error_to_string(err)), none2()];
      }
    }
  } else if (message2 instanceof UserClickedShareButton2) {
    let post_id = message2.post_id;
    let text4 = message2.text;
    return handle_share_button(model, post_id, text4);
  } else if (message2 instanceof LinkCopied) {
    let res = message2[0];
    if (res instanceof Ok2) {
      if (model instanceof LoggedIn) {
        let model$1 = model[0];
        return [
          new LoggedIn(new LoggedInModel((() => {
            let _record = model$1.shared_state;
            return new SharedState(_record.profile, Option$None$const, (() => {
              let $ = model$1.shared_state.pending_share;
              if ($ instanceof Some) {
                let link = $[0];
                return prepend2(model$1.shared_state.shared_posts, link);
              } else {
                return model$1.shared_state.shared_posts;
              }
            })(), _record.current_route, _record.current_page, _record.loading_posts, _record.page_model, _record.error);
          })(), model$1.pending_repost, model$1.reposted_posts, model$1.followed_users, model$1.posts, model$1.home_pagination, model$1.current_user, model$1.show_report_modal, model$1.pending_report, model$1.reported_users, model$1.deleting_posts, model$1.reports, model$1.navbar_search, model$1.following_search)),
          none2()
        ];
      } else {
        let model$1 = model[0];
        return [
          new Public(new PublicModel((() => {
            let _record = model$1.shared_state;
            return new SharedState(_record.profile, Option$None$const, (() => {
              let $ = model$1.shared_state.pending_share;
              if ($ instanceof Some) {
                let link = $[0];
                return prepend2(model$1.shared_state.shared_posts, link);
              } else {
                return model$1.shared_state.shared_posts;
              }
            })(), _record.current_route, _record.current_page, _record.loading_posts, _record.page_model, _record.error);
          })(), model$1.token)),
          none2()
        ];
      }
    } else {
      if (model instanceof LoggedIn) {
        let model$1 = model[0];
        return [
          new LoggedIn(new LoggedInModel((() => {
            let _record = model$1.shared_state;
            return new SharedState(_record.profile, Option$None$const, _record.shared_posts, _record.current_route, _record.current_page, _record.loading_posts, _record.page_model, _record.error);
          })(), model$1.pending_repost, model$1.reposted_posts, model$1.followed_users, model$1.posts, model$1.home_pagination, model$1.current_user, model$1.show_report_modal, model$1.pending_report, model$1.reported_users, model$1.deleting_posts, model$1.reports, model$1.navbar_search, model$1.following_search)),
          none2()
        ];
      } else {
        let model$1 = model[0];
        return [
          new Public(new PublicModel((() => {
            let _record = model$1.shared_state;
            return new SharedState(_record.profile, Option$None$const, _record.shared_posts, _record.current_route, _record.current_page, _record.loading_posts, _record.page_model, _record.error);
          })(), model$1.token)),
          none2()
        ];
      }
    }
  } else if (message2 instanceof ServerLoggedOutUser) {
    let res = message2[0];
    if (res instanceof Ok2) {
      return [empty_state(), none2()];
    } else {
      let err = res[0];
      return [set_error(model, rsvp_error_to_string(err)), none2()];
    }
  } else if (message2 instanceof ServerReturnedAuthUser) {
    let res = message2[0];
    if (res instanceof Ok2) {
      let user = res[0];
      if (model instanceof LoggedIn) {
        return [model, none2()];
      } else {
        let model$1 = model[0];
        let $ = model$1.shared_state.current_route;
        if ($ instanceof Home) {
          return [
            (() => {
              let _pipe = set_user(model$1, user);
              let _pipe$1 = set_route(_pipe, Route$Home$const);
              return set_loading_posts(_pipe$1, true);
            })(),
            batch(prepend(fetch_posts(model$1.shared_state.current_page), prepend(fetch_reported_users(), List$Empty$const)))
          ];
        } else if ($ instanceof Login) {
          return [
            (() => {
              let _pipe = set_user(model$1, user);
              let _pipe$1 = set_route(_pipe, Route$Home$const);
              return set_loading_posts(_pipe$1, true);
            })(),
            batch(prepend(fetch_posts(model$1.shared_state.current_page), prepend(fetch_reported_users(), List$Empty$const)))
          ];
        } else if ($ instanceof Following) {
          return [
            (() => {
              let _pipe = set_user(model$1, user);
              return set_route(_pipe, Route$Following$const);
            })(),
            (() => {
              let _pipe = fetch_followed_users();
              return map8(_pipe, (var0) => {
                return new FollowingMessage(var0);
              });
            })()
          ];
        } else if ($ instanceof Profile) {
          return [
            (() => {
              let _pipe = set_user(model$1, user);
              let _pipe$1 = set_route(_pipe, Route$Profile$const);
              return set_loading_posts(_pipe$1, true);
            })(),
            (() => {
              let _pipe = fetch_auth_user_profile(model$1.shared_state.current_page);
              return map8(_pipe, (var0) => {
                return new ProfileMessage(var0);
              });
            })()
          ];
        } else if ($ instanceof Report2) {
          return [
            (() => {
              let _pipe = set_user(model$1, user);
              return set_route(_pipe, Route$Report$const);
            })(),
            (() => {
              let _pipe = fetch_pending_reports();
              return map8(_pipe, (var0) => {
                return new ReportPageMessage(var0);
              });
            })()
          ];
        } else {
          return [set_user(model$1, user), none2()];
        }
      }
    } else {
      let err = res[0];
      if (err instanceof HttpError && err[0].status === 401) {
        return [empty_state(), none2()];
      } else {
        return [
          (() => {
            let _pipe = set_route(model, Route$Login$const);
            return set_error(_pipe, rsvp_error_to_string(err));
          })(),
          none2()
        ];
      }
    }
  } else if (message2 instanceof ServerReturnedOptionalAuthUser) {
    let res = message2[0];
    if (res instanceof Ok2) {
      let user = res[0];
      if (model instanceof LoggedIn) {
        return [model, none2()];
      } else {
        let model$1 = model[0];
        let $ = model$1.shared_state.current_route;
        if ($ instanceof User) {
          let username = $.username;
          return [
            (() => {
              let _pipe = set_user(model$1, user);
              return set_loading_posts(_pipe, true);
            })(),
            batch(prepend(fetch_profile(username, model$1.shared_state.current_page), prepend(fetch_reported_users(), List$Empty$const)))
          ];
        } else {
          return [set_user(model$1, user), none2()];
        }
      }
    } else {
      let err = res[0];
      if (model instanceof LoggedIn) {
        let model$1 = model[0];
        return [
          (() => {
            let _pipe = new LoggedIn(new LoggedInModel(model$1.shared_state, model$1.pending_repost, model$1.reposted_posts, model$1.followed_users, model$1.posts, model$1.home_pagination, Option$None$const, model$1.show_report_modal, model$1.pending_report, model$1.reported_users, model$1.deleting_posts, model$1.reports, model$1.navbar_search, model$1.following_search));
            return set_error(_pipe, rsvp_error_to_string(err));
          })(),
          none2()
        ];
      } else {
        return [model, none2()];
      }
    }
  } else if (message2 instanceof ServerReturnedPostList) {
    let res = message2[0];
    if (res instanceof Ok2) {
      let paginated = res[0];
      if (model instanceof LoggedIn) {
        let model$1 = model[0];
        return [
          new LoggedIn(new LoggedInModel((() => {
            let _record = model$1.shared_state;
            return new SharedState(_record.profile, _record.pending_share, _record.shared_posts, _record.current_route, paginated.pagination.page, false, _record.page_model, _record.error);
          })(), model$1.pending_repost, model$1.reposted_posts, model$1.followed_users, paginated.posts, paginated.pagination, model$1.current_user, model$1.show_report_modal, model$1.pending_report, model$1.reported_users, model$1.deleting_posts, model$1.reports, model$1.navbar_search, model$1.following_search)),
          none2()
        ];
      } else {
        return [model, none2()];
      }
    } else {
      if (model instanceof LoggedIn) {
        return [
          (() => {
            let _pipe = set_loading_posts(model, false);
            return set_error(_pipe, "failed to get posts");
          })(),
          none2()
        ];
      } else {
        return [model, none2()];
      }
    }
  } else if (message2 instanceof ServerReturnedUserProfile) {
    let res = message2[0];
    if (res instanceof Ok2) {
      let profile = res[0];
      if (model instanceof LoggedIn) {
        let model$1 = model[0];
        return [
          new LoggedIn(new LoggedInModel((() => {
            let _record = model$1.shared_state;
            return new SharedState(new Some(profile), _record.pending_share, _record.shared_posts, _record.current_route, profile.pagination.page, false, _record.page_model, _record.error);
          })(), model$1.pending_repost, model$1.reposted_posts, model$1.followed_users, model$1.posts, model$1.home_pagination, model$1.current_user, model$1.show_report_modal, model$1.pending_report, model$1.reported_users, model$1.deleting_posts, model$1.reports, model$1.navbar_search, model$1.following_search)),
          none2()
        ];
      } else {
        let model$1 = model[0];
        return [
          new Public(new PublicModel((() => {
            let _record = model$1.shared_state;
            return new SharedState(new Some(profile), _record.pending_share, _record.shared_posts, _record.current_route, profile.pagination.page, false, _record.page_model, _record.error);
          })(), model$1.token)),
          none2()
        ];
      }
    } else {
      if (model instanceof LoggedIn) {
        return [
          (() => {
            let _pipe = set_loading_posts(model, false);
            return set_error(_pipe, "failed to get profile");
          })(),
          none2()
        ];
      } else {
        return [
          (() => {
            let _pipe = set_loading_posts(model, false);
            return set_error(_pipe, "failed to get profile");
          })(),
          none2()
        ];
      }
    }
  } else if (message2 instanceof ServerCreatedReport) {
    let res = message2[0];
    if (res instanceof Ok2) {
      if (model instanceof LoggedIn) {
        let model$1 = model[0];
        return [
          new LoggedIn(new LoggedInModel(model$1.shared_state, model$1.pending_repost, model$1.reposted_posts, model$1.followed_users, model$1.posts, model$1.home_pagination, model$1.current_user, model$1.show_report_modal, Option$None$const, model$1.reported_users, model$1.deleting_posts, model$1.reports, model$1.navbar_search, model$1.following_search)),
          none2()
        ];
      } else {
        return [model, none2()];
      }
    } else {
      let err = res[0];
      if (model instanceof LoggedIn) {
        return [set_error(model, rsvp_error_to_string(err)), none2()];
      } else {
        return [model, none2()];
      }
    }
  } else if (message2 instanceof ServerReturnedReportedUsers) {
    let res = message2[0];
    if (res instanceof Ok2) {
      let reported_users = res[0];
      if (model instanceof LoggedIn) {
        let model$1 = model[0];
        return [
          new LoggedIn(new LoggedInModel(model$1.shared_state, model$1.pending_repost, model$1.reposted_posts, model$1.followed_users, model$1.posts, model$1.home_pagination, model$1.current_user, model$1.show_report_modal, model$1.pending_report, reported_users, model$1.deleting_posts, model$1.reports, model$1.navbar_search, model$1.following_search)),
          none2()
        ];
      } else {
        return [model, none2()];
      }
    } else {
      let err = res[0];
      return [set_error(model, rsvp_error_to_string(err)), none2()];
    }
  } else if (message2 instanceof ServerDeletedPost) {
    let id2 = message2.id;
    let res = message2.res;
    let _block;
    if (model instanceof LoggedIn) {
      let model$12 = model[0];
      _block = new LoggedIn(new LoggedInModel(model$12.shared_state, model$12.pending_repost, model$12.reposted_posts, model$12.followed_users, model$12.posts, model$12.home_pagination, model$12.current_user, model$12.show_report_modal, model$12.pending_report, model$12.reported_users, filter(model$12.deleting_posts, (post_id) => {
        return post_id !== id2;
      }), model$12.reports, model$12.navbar_search, model$12.following_search));
    } else {
      _block = model;
    }
    let model$1 = _block;
    if (res instanceof Ok2) {
      if (model$1 instanceof LoggedIn) {
        let logged_in = model$1[0];
        let $ = logged_in.shared_state.current_route;
        if ($ instanceof Home) {
          let _block$1;
          let $1 = length2(logged_in.posts) <= 1 && logged_in.home_pagination.page > 1;
          if ($1) {
            _block$1 = logged_in.home_pagination.page - 1;
          } else {
            _block$1 = logged_in.home_pagination.page;
          }
          let target_page = _block$1;
          update_page_query(target_page);
          return [set_loading_posts(model$1, true), fetch_posts(target_page)];
        } else if ($ instanceof User) {
          let username = $.username;
          let _block$1;
          let $1 = logged_in.shared_state.profile;
          if ($1 instanceof Some) {
            let p2 = $1[0];
            let $2 = length2(p2.posts) <= 1 && p2.pagination.page > 1;
            if ($2) {
              _block$1 = p2.pagination.page - 1;
            } else {
              _block$1 = p2.pagination.page;
            }
          } else {
            _block$1 = logged_in.shared_state.current_page;
          }
          let target_page = _block$1;
          update_page_query(target_page);
          return [
            set_loading_posts(model$1, true),
            fetch_profile(username, target_page)
          ];
        } else if ($ instanceof Profile) {
          let _block$1;
          let $1 = logged_in.shared_state.profile;
          if ($1 instanceof Some) {
            let p2 = $1[0];
            let $2 = length2(p2.posts) <= 1 && p2.pagination.page > 1;
            if ($2) {
              _block$1 = p2.pagination.page - 1;
            } else {
              _block$1 = p2.pagination.page;
            }
          } else {
            _block$1 = logged_in.shared_state.current_page;
          }
          let target_page = _block$1;
          update_page_query(target_page);
          return [
            set_loading_posts(model$1, true),
            (() => {
              let _pipe = fetch_auth_user_profile(target_page);
              return map8(_pipe, (var0) => {
                return new ProfileMessage(var0);
              });
            })()
          ];
        } else {
          return [model$1, none2()];
        }
      } else {
        return [model$1, none2()];
      }
    } else {
      let err = res[0];
      return [set_error(model$1, rsvp_error_to_string(err)), none2()];
    }
  } else if (message2 instanceof UserSearchDebounceElapsed) {
    let target3 = message2.target;
    let request_id = message2.request_id;
    let query = message2.query;
    if (model instanceof LoggedIn) {
      let logged_in = model[0];
      let current = get_search_model(logged_in, target3);
      let $ = current.request_id === request_id;
      if ($) {
        return [
          new LoggedIn(logged_in),
          search_users(target3, request_id, query)
        ];
      } else {
        return [new LoggedIn(logged_in), none2()];
      }
    } else {
      return [model, none2()];
    }
  } else if (message2 instanceof ServerReturnedUserSearch) {
    let target3 = message2.target;
    let request_id = message2.request_id;
    let res = message2.res;
    if (model instanceof LoggedIn) {
      let logged_in = model[0];
      let current = get_search_model(logged_in, target3);
      let $ = current.request_id === request_id;
      if ($) {
        if (res instanceof Ok2) {
          let results = res[0];
          let next_search = new UserSearchModel(current.query, results, false, current.open, current.pending_usernames, current.request_id);
          return [
            new LoggedIn(set_search_model(logged_in, target3, next_search)),
            none2()
          ];
        } else {
          let next_search = new UserSearchModel(current.query, current.results, false, current.open, current.pending_usernames, current.request_id);
          return [
            new LoggedIn(set_search_model(logged_in, target3, next_search)),
            none2()
          ];
        }
      } else {
        return [new LoggedIn(logged_in), none2()];
      }
    } else {
      return [model, none2()];
    }
  } else if (message2 instanceof ServerFollowedFromSearch) {
    let username = message2.username;
    let res = message2.res;
    if (model instanceof LoggedIn) {
      let logged_in = model[0];
      if (res instanceof Ok2) {
        let _block;
        let $ = contains(logged_in.followed_users, username);
        if ($) {
          _block = logged_in.followed_users;
        } else {
          _block = prepend2(logged_in.followed_users, username);
        }
        let next_followed = _block;
        let _block$1;
        let _record = map_both_searches(logged_in, (search3) => {
          return update_search_follow_state(search3, username, true);
        });
        _block$1 = new LoggedInModel(_record.shared_state, _record.pending_repost, _record.reposted_posts, next_followed, _record.posts, _record.home_pagination, _record.current_user, _record.show_report_modal, _record.pending_report, _record.reported_users, _record.deleting_posts, _record.reports, _record.navbar_search, _record.following_search);
        let updated = _block$1;
        return [new LoggedIn(updated), refresh_after_follow_change(updated)];
      } else {
        return [
          (() => {
            let _pipe = new LoggedIn(map_both_searches(logged_in, (search3) => {
              return clear_pending_search_user(search3, username);
            }));
            return set_error(_pipe, "failed following user");
          })(),
          none2()
        ];
      }
    } else {
      return [model, none2()];
    }
  } else {
    let username = message2.username;
    let res = message2.res;
    if (model instanceof LoggedIn) {
      let logged_in = model[0];
      if (res instanceof Ok2) {
        let _block;
        let _record = map_both_searches(logged_in, (search3) => {
          return update_search_follow_state(search3, username, false);
        });
        _block = new LoggedInModel(_record.shared_state, _record.pending_repost, _record.reposted_posts, filter(logged_in.followed_users, (u) => {
          return u !== username;
        }), _record.posts, _record.home_pagination, _record.current_user, _record.show_report_modal, _record.pending_report, _record.reported_users, _record.deleting_posts, _record.reports, _record.navbar_search, _record.following_search);
        let updated = _block;
        return [new LoggedIn(updated), refresh_after_follow_change(updated)];
      } else {
        return [
          (() => {
            let _pipe = new LoggedIn(map_both_searches(logged_in, (search3) => {
              return clear_pending_search_user(search3, username);
            }));
            return set_error(_pipe, "failed unfollowing user");
          })(),
          none2()
        ];
      }
    } else {
      return [model, none2()];
    }
  }
}
function get_optional_auth_user() {
  let url = "/v1/session";
  let decoder = field("user", auth_user_decoder(), (user) => {
    return success(user);
  });
  let handler = expect_json(decoder, (var0) => {
    return new ServerReturnedOptionalAuthUser(var0);
  });
  return get3(url, handler);
}
function get_auth_user() {
  let url = "/v1/me";
  let decoder = field("user", auth_user_decoder(), (user) => {
    return success(user);
  });
  let handler = expect_json(decoder, (var0) => {
    return new ServerReturnedAuthUser(var0);
  });
  return get3(url, handler);
}
function init3(_) {
  let initial_route = get_route();
  let initial_page = get_page();
  let _block;
  if (initial_route instanceof Home) {
    _block = get_auth_user();
  } else if (initial_route instanceof CreatePost) {
    _block = get_auth_user();
  } else if (initial_route instanceof Following) {
    _block = get_auth_user();
  } else if (initial_route instanceof Profile) {
    _block = get_auth_user();
  } else if (initial_route instanceof Report2) {
    _block = get_auth_user();
  } else {
    _block = get_optional_auth_user();
  }
  let route_effect = _block;
  let _block$1;
  if (initial_route instanceof Activate) {
    let token2 = initial_route.token;
    _block$1 = token2;
  } else {
    _block$1 = Option$None$const;
  }
  let token = _block$1;
  let model = new Public(new PublicModel(new SharedState(Option$None$const, Option$None$const, List$Empty$const, initial_route, initial_page, false, init2(initial_route), Option$None$const), token));
  return [model, route_effect];
}
function main() {
  let app = application(init3, update2, view10);
  let $ = start4(app, "#app", undefined);
  if (!($ instanceof Ok2)) {
    throw makeError("let_assert", FILEPATH2, "client", 33, "main", "Pattern match failed, no pattern matched the value.", { value: $, start: 790, end: 839, pattern_start: 801, pattern_end: 806 });
  }
  return;
}
function echo2(value3, message2, file, line) {
  const grey = "\x1B[90m";
  const reset_color = "\x1B[39m";
  const file_line = `${file}:${line}`;
  const inspector = new Echo$Inspector2;
  const string_value = inspector.inspect(value3);
  const string_message = message2 === undefined ? "" : " " + message2;
  if (globalThis.process?.stderr?.write) {
    const string6 = `${grey}${file_line}${reset_color}${string_message}
${string_value}
`;
    globalThis.process.stderr.write(string6);
  } else if (globalThis.Deno) {
    const string6 = `${grey}${file_line}${reset_color}${string_message}
${string_value}
`;
    globalThis.Deno.stderr.writeSync(new TextEncoder().encode(string6));
  } else {
    const string6 = `${file_line}${string_message}
${string_value}`;
    globalThis.console.log(string6);
  }
  return value3;
}

class Echo$Inspector2 {
  #references = new globalThis.Set;
  #isDict(value3) {
    try {
      const empty_dict = make();
      const dict_class = empty_dict.constructor;
      return value3 instanceof dict_class;
    } catch {
      return false;
    }
  }
  #float(float3) {
    const string6 = float3.toString().replace("+", "");
    if (string6.indexOf(".") >= 0) {
      return string6;
    } else {
      const index5 = string6.indexOf("e");
      if (index5 >= 0) {
        return string6.slice(0, index5) + ".0" + string6.slice(index5);
      } else if (globalThis.Number.isInteger(float3)) {
        return string6 + ".0";
      } else {
        return "//js(" + string6 + ")";
      }
    }
  }
  inspect(v) {
    const t = typeof v;
    if (v === true)
      return "True";
    if (v === false)
      return "False";
    if (v === null)
      return "//js(null)";
    if (v === undefined)
      return "Nil";
    if (t === "string")
      return this.#string(v);
    if (t === "bigint" || globalThis.Number.isSafeInteger(v))
      return v.toString();
    if (t === "number")
      return this.#float(v);
    if (v instanceof UtfCodepoint)
      return this.#utfCodepoint(v);
    if (v instanceof BitArray)
      return this.#bit_array(v);
    if (v instanceof globalThis.RegExp)
      return `//js(${v})`;
    if (v instanceof globalThis.Date)
      return `//js(Date("${v.toISOString()}"))`;
    if (v instanceof globalThis.Error)
      return `//js(${v.toString()})`;
    if (v instanceof globalThis.Function) {
      const args = [];
      for (const i of globalThis.Array(v.length).keys())
        args.push(globalThis.String.fromCharCode(i + 97));
      return `//fn(${args.join(", ")}) { ... }`;
    }
    if (this.#references.size === this.#references.add(v).size) {
      return "//js(circular reference)";
    }
    let printed;
    if (globalThis.Array.isArray(v)) {
      printed = `#(${v.map((v2) => this.inspect(v2)).join(", ")})`;
    } else if (v instanceof List) {
      printed = this.#list(v);
    } else if (v instanceof CustomType) {
      printed = this.#customType(v);
    } else if (this.#isDict(v)) {
      printed = this.#dict(v);
    } else if (v instanceof Set) {
      return `//js(Set(${[...v].map((v2) => this.inspect(v2)).join(", ")}))`;
    } else {
      printed = this.#object(v);
    }
    this.#references.delete(v);
    return printed;
  }
  #object(v) {
    const name2 = globalThis.Object.getPrototypeOf(v)?.constructor?.name || "Object";
    const props = [];
    for (const k of globalThis.Object.keys(v)) {
      props.push(`${this.inspect(k)}: ${this.inspect(v[k])}`);
    }
    const body2 = props.length ? " " + props.join(", ") + " " : "";
    const head = name2 === "Object" ? "" : name2 + " ";
    return `//js(${head}{${body2}})`;
  }
  #dict(map11) {
    let body2 = "dict.from_list([";
    let first = true;
    let key_value_pairs = fold(map11, [], (pairs, key2, value3) => {
      pairs.push([key2, value3]);
      return pairs;
    });
    key_value_pairs.sort();
    key_value_pairs.forEach(([key2, value3]) => {
      if (!first)
        body2 = body2 + ", ";
      body2 = body2 + "#(" + this.inspect(key2) + ", " + this.inspect(value3) + ")";
      first = false;
    });
    return body2 + "])";
  }
  #customType(record) {
    const props = globalThis.Object.keys(record).map((label3) => {
      const value3 = this.inspect(record[label3]);
      return isNaN(parseInt(label3)) ? `${label3}: ${value3}` : value3;
    }).join(", ");
    return props ? `${record.constructor.name}(${props})` : record.constructor.name;
  }
  #list(list4) {
    if (list4 instanceof Empty) {
      return "[]";
    }
    let char_out = 'charlist.from_string("';
    let list_out = "[";
    let current = list4;
    while (current instanceof NonEmpty) {
      let element4 = current.head;
      current = current.tail;
      if (list_out !== "[") {
        list_out += ", ";
      }
      list_out += this.inspect(element4);
      if (char_out) {
        if (globalThis.Number.isInteger(element4) && element4 >= 32 && element4 <= 126) {
          char_out += globalThis.String.fromCharCode(element4);
        } else {
          char_out = null;
        }
      }
    }
    if (char_out) {
      return char_out + '")';
    } else {
      return list_out + "]";
    }
  }
  #string(str) {
    let new_str = '"';
    for (let i = 0;i < str.length; i++) {
      const char = str[i];
      switch (char) {
        case `
`:
          new_str += "\\n";
          break;
        case "\r":
          new_str += "\\r";
          break;
        case "\t":
          new_str += "\\t";
          break;
        case "\f":
          new_str += "\\f";
          break;
        case "\\":
          new_str += "\\\\";
          break;
        case '"':
          new_str += "\\\"";
          break;
        default:
          if (char < " " || char > "~" && char < " ") {
            new_str += "\\u{" + char.charCodeAt(0).toString(16).toUpperCase().padStart(4, "0") + "}";
          } else {
            new_str += char;
          }
      }
    }
    new_str += '"';
    return new_str;
  }
  #utfCodepoint(codepoint2) {
    return `//utfcodepoint(${globalThis.String.fromCodePoint(codepoint2.value)})`;
  }
  #bit_array(bits2) {
    if (bits2.bitSize === 0) {
      return "<<>>";
    }
    let acc = "<<";
    for (let i = 0;i < bits2.byteSize - 1; i++) {
      acc += bits2.byteAt(i).toString();
      acc += ", ";
    }
    if (bits2.byteSize * 8 === bits2.bitSize) {
      acc += bits2.byteAt(bits2.byteSize - 1).toString();
    } else {
      const trailingBitsCount = bits2.bitSize % 8;
      acc += bits2.byteAt(bits2.byteSize - 1) >> 8 - trailingBitsCount;
      acc += `:size(${trailingBitsCount})`;
    }
    acc += ">>";
    return acc;
  }
}

// .lustre/build/client.mjs
main();
