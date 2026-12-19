// All OCR assets are local. Terminating the worker also releases its image buffers.
window.dompetkuScan = async (bytes, cropped) => {
  const base = new URL('ocr/', document.baseURI).href;
  const bitmap = await createImageBitmap(new Blob([bytes]));
  const canvas = document.createElement('canvas');
  const scale = cropped ? Math.min(3, 1600 / bitmap.width) : 1;
  const pad = cropped ? 16 : 0;
  const w = Math.round(bitmap.width * scale);
  const h = Math.round(bitmap.height * scale);
  canvas.width = w + pad * 2;
  canvas.height = h + pad * 2;
  const ctx = canvas.getContext('2d', {willReadFrequently: true});
  ctx.drawImage(bitmap, pad, pad, w, h);
  bitmap.close();
  const data = ctx.getImageData(pad, pad, w, h).data;
  let sum = 0;
  for (let i = 0; i < data.length; i += 64) sum += data[i + 1];
  if (sum < 128 * Math.ceil(data.length / 64)) {
    ctx.globalCompositeOperation = 'difference';
    ctx.fillStyle = '#fff';
    ctx.fillRect(pad, pad, w, h);
  }
  ctx.globalCompositeOperation = 'destination-over';
  ctx.fillStyle = '#fff';
  ctx.fillRect(0, 0, canvas.width, canvas.height);

  const worker = await Tesseract.createWorker('eng', 1, {
    workerPath: base + 'worker.min.js',
    workerBlobURL: false,
    corePath: base + 'tesseract-core-lstm.wasm.js',
    langPath: base, cacheMethod: 'none',
    errorHandler: () => {},
  });
  try {
    await worker.setParameters({
      tessedit_pageseg_mode: cropped ? '7' : '11',
      ...(cropped ? {tessedit_char_whitelist: 'Rp0123456789.,'} : {}),
    });
    const result = await worker.recognize(canvas, {}, {blocks: true});
    const lines = [];
    for (const block of result.data.blocks || []) {
      for (const paragraph of block.paragraphs) {
        for (const line of paragraph.lines) {
          lines.push(line.words.map(({text, bbox: b}) => [
            text, (b.x0 - pad) / w, (b.y0 - pad) / h,
            (b.x1 - pad) / w, (b.y1 - pad) / h,
          ]));
        }
      }
    }
    return JSON.stringify(lines);
  } finally {
    await worker.terminate();
  }
};
