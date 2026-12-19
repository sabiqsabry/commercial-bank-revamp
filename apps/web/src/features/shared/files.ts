export function downloadText(name: string, text: string, type = 'text/plain') {
  const url = URL.createObjectURL(new Blob([text], { type: `${type};charset=utf-8` }));
  const a = document.createElement('a');
  a.href = url;
  a.download = name;
  a.click();
  setTimeout(() => URL.revokeObjectURL(url), 1000);
}

export const receiptText = (rows: (readonly [string, string])[]) =>
  ['ComBank Digital — UNOFFICIAL concept receipt (demo data)', '', ...rows.map(([k, v]) => `${k}: ${v}`)].join('\n');
