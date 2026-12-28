// Il limite è identico a quello della vista Flutter. Conserviamo un solo
// buffer binario della dimensione finale durante il passaggio dalla WebView.
const massimo = 3750000;

export function chunks(length) {
  if (!Number.isInteger(length) || length < 20 || length > massimo) {
    throw new RangeError('GLB');
  }
  const bytes = new Uint8Array(length);
  let offset = 0;
  return {
    push(data) {
      if (typeof data !== 'string' || !data.length || data.length > 65536) {
        throw new RangeError('Blocco GLB');
      }
      if (bytes.setFromBase64) {
        const {read, written} = bytes.subarray(offset).setFromBase64(data);
        if (read !== data.length) throw new RangeError('Blocco GLB');
        offset += written;
        return;
      }
      // WebKit precedenti a setFromBase64.
      const binary = atob(data);
      if (offset + binary.length > length) throw new RangeError('Blocco GLB');
      for (let i = 0; i < binary.length; i++) bytes[offset++] = binary.charCodeAt(i);
    },
    finish() {
      if (offset !== length) throw new RangeError('GLB incompleto');
      return bytes.buffer;
    },
  };
}

export function verifica(data) {
  if (!(data instanceof ArrayBuffer) || data.byteLength < 20 || data.byteLength > massimo) {
    throw new RangeError('GLB');
  }
  const v = new DataView(data);
  if (v.getUint32(0, true) !== 0x46546c67 || v.getUint32(4, true) !== 2 ||
      v.getUint32(8, true) !== data.byteLength || v.getUint32(16, true) !== 0x4e4f534a) {
    throw new Error('GLB');
  }
  const json = new Uint8Array(data, 20, v.getUint32(12, true));
  const gltf = JSON.parse(new TextDecoder().decode(json));
  if ([...gltf.buffers, ...(gltf.images || [])].some(item => 'uri' in item)) {
    throw new Error('GLB esterno');
  }
}
