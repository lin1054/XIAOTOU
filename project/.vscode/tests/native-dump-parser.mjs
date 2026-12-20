// Tiny synthetic binary fixtures: no process access, real dumps, or symbols.
import assert from 'node:assert/strict';
import { inspectMinidump } from '../../tools/inspect-native-dump.mjs';

function fixture({ exception = true, memoryList = false, memory64 = false, stackSize = 64 } = {}) {
  const buffer = Buffer.alloc(4096), count = 3 + Number(exception) + Number(memoryList) + Number(memory64);
  let cursor = 32 + count * 12;
  const reserve = size => { const offset = cursor; cursor = (cursor + size + 3) & ~3; return offset; };
  const system = reserve(56), modules = reserve(112), threads = reserve(52);
  const error = exception ? reserve(168) : null;
  const ranges = memoryList ? reserve(20) : null, ranges64 = memory64 ? reserve(32) : null;
  const context = reserve(204), stack = reserve(stackSize);
  const moduleName = Buffer.from('C:\\Game\\魔兽\\War3.exe', 'utf16le'), name = reserve(4 + moduleName.length);
  const put32 = (offset, value) => buffer.writeUInt32LE(value, offset);
  const put64 = (offset, value) => buffer.writeBigUInt64LE(BigInt(value), offset);
  const location = (offset, size, rva) => { put32(offset, size); put32(offset + 4, rva); };
  buffer.write('MDMP'); put32(4, 0xa793); put32(8, count); put32(12, 32); put32(20, 1710000000);
  const entries = [[7, 56, system], [4, 112, modules], [3, 52, threads]];
  if (exception) entries.push([6, 168, error]);
  if (memoryList) entries.push([5, 20, ranges]);
  if (memory64) entries.push([9, 32, ranges64]);
  entries.forEach(([type, size, rva], index) => { put32(32 + index * 12, type); location(36 + index * 12, size, rva); });
  buffer.writeUInt16LE(0, system); buffer[system + 6] = 8; put32(system + 8, 10); put32(system + 16, 19045);
  put32(modules, 1); put64(modules + 4, 0x400000); put32(modules + 12, 0x10000); put32(modules + 24, name);
  put32(name, moduleName.length); moduleName.copy(buffer, name + 4);
  put32(threads, 1); put32(threads + 4, 11); put64(threads + 28, 0x1000);
  location(threads + 36, stackSize, stack); location(threads + 44, 204, context);
  put32(context, 0x10003); put32(context + 180, 0x1010); put32(context + 184, 0x401234); put32(context + 196, 0x1000);
  // I386 FloatSave bytes can resemble AMD64 flags; they must not override
  // a valid I386 ContextFlags field at offset zero.
  put32(context + 48, 0x100007);
  put32(stack + 16, 0x1020); put32(stack + 20, 0x402000);
  put32(stack + 32, 0); put32(stack + 36, 0x403000);
  if (exception) {
    put32(error, 11); put32(error + 8, 0xc0000005); put64(error + 24, 0x401234);
    put32(error + 32, 2); put64(error + 40, 1); put64(error + 48, 0xdeadbeef); location(error + 160, 204, context);
  }
  if (memoryList) { put32(ranges, 1); put64(ranges + 4, 0x1000); location(ranges + 12, stackSize, stack); }
  if (memory64) { put64(ranges64, 1); put64(ranges64 + 8, stack); put64(ranges64 + 16, 0x1000); put64(ranges64 + 24, stackSize); }
  return { buffer: buffer.subarray(0, cursor), system, modules, threads, error, context, stack, ranges64, put32, put64 };
}

const valid = fixture({ memoryList: true, memory64: true });
const parsed = inspectMinidump(valid.buffer);
assert.equal(parsed.status, 'parsed');
assert.equal(parsed.exception.instruction.module, 'War3.exe');
assert.equal(parsed.exception.instruction.rva, '0x1234');
assert.equal(parsed.exception.accessOperation, 'write');
assert.equal(parsed.exception.faultAddress, '0xDEADBEEF');
assert.equal(parsed.faultThread.context.registers.eip, '0x401234');
assert.equal(parsed.faultThread.context.registers.esp, '0x1000');
assert.equal(parsed.faultThread.frameChain.frames.length, 2);
assert.equal(parsed.faultThread.frameChain.frames[1].returnAddress.rva, '0x3000');
assert.equal(parsed.faultThread.frameChain.stopReason, 'Null frame pointer');

const plain = fixture({ exception: false });
assert.throws(() => inspectMinidump(plain.buffer), /ExceptionStream is absent/);
const external = inspectMinidump(plain.buffer, { threadId: 11, address: '0x401234', code: '0xC0000005', parameters: ['0', '0x12340000'] });
assert.equal(external.exception.source, 'external metadata');
assert.equal(external.exception.accessOperation, 'read');
assert.equal(external.faultThread.frameChain.frames.length, 2);

plain.put32(plain.context, 0); // A normal AMD64 dump of a WOW64 process.
plain.buffer.writeUInt16LE(9, plain.system);
const unsupported = inspectMinidump(plain.buffer, { threadId: 11, address: '0x401234' });
assert.equal(unsupported.status, 'partial');
assert.match(unsupported.faultThread.context.reason, /AMD64_CONTEXT/);
const wow64 = inspectMinidump(plain.buffer, { threadId: 11, address: '0x401234', wow64Context: {
  eip: '0x401234', esp: '0x1000', ebp: '0x1010', stackAddress: '0x1000', stackHex: plain.buffer.subarray(plain.stack, plain.stack + 64).toString('hex'),
} });
assert.equal(wow64.faultThread.context.source, 'external metadata wow64Context');
assert.equal(wow64.faultThread.frameChain.frames.length, 2);
assert.match(wow64.faultThread.frameChain.stack.source, /external metadata/);

const cyclic = fixture(); cyclic.put32(cyclic.stack + 16, 0x1010);
assert.match(inspectMinidump(cyclic.buffer).faultThread.frameChain.stopReason, /cyclic/);
const missingStack = fixture(); missingStack.put32(missingStack.context + 196, 0x2000);
assert.match(inspectMinidump(missingStack.buffer).faultThread.frameChain.stopReason, /ESP is outside/);
const limited = fixture({ stackSize: 512 }); limited.put32(limited.context + 180, 0x1000);
for (let index = 0; index < 40; index++) { limited.put32(limited.stack + index * 8, 0x1000 + (index + 1) * 8); limited.put32(limited.stack + index * 8 + 4, 0x402000); }
assert.equal(inspectMinidump(limited.buffer).faultThread.frameChain.frames.length, 32);
assert.match(inspectMinidump(limited.buffer).faultThread.frameChain.stopReason, /limit/);

assert.throws(() => inspectMinidump(valid.buffer.subarray(0, 20)), /MINIDUMP_HEADER/);
const badName = fixture(); badName.put32(badName.modules + 24, badName.buffer.length + 1);
assert.throws(() => inspectMinidump(badName.buffer), /exceeds/);
const badCount = fixture(); badCount.put32(badCount.threads, 1000);
assert.throws(() => inspectMinidump(badCount.buffer), /invalid count/);
const badException = fixture(); badException.put32(badException.error + 32, 16);
assert.throws(() => inspectMinidump(badException.buffer), /parameter count/);
const badMemory = fixture({ memory64: true }); badMemory.put64(badMemory.ranges64 + 8, 0xffffffffffffffffn);
assert.throws(() => inspectMinidump(badMemory.buffer), /captured memory exceeds/);
assert.throws(() => inspectMinidump(plain.buffer, { threadId: 12, address: '0x401234' }), /not present/);
console.log('PASS: minidump SDK offsets, I386/metadata WOW64 contexts, module RVAs, exception and memory streams, bounded EBP links, cycles and malformed range/count rejection');
