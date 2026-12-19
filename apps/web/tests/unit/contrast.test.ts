import { describe, expect, it } from 'vitest';
import tokens from '../../src/shared/tokens.json';

type RGB = [number, number, number];
const rgb = (hex: string) => [1, 3, 5].map((i) => parseInt(hex.slice(i, i + 2), 16)) as RGB;
const mix = (a: string, b: string, share: number) =>
  `#${rgb(a).map((v, i) => Math.round(v * share + rgb(b)[i]! * (1 - share)).toString(16).padStart(2, '0')).join('')}`;
const lum = (hex: string) =>
  rgb(hex).map((v) => v / 255).map((v) => (v <= 0.04045 ? v / 12.92 : ((v + 0.055) / 1.055) ** 2.4))
    .reduce((s, v, i) => s + v * [0.2126, 0.7152, 0.0722][i]!, 0);
const ratio = (a: string, b: string) => {
  const [x, y] = [lum(a), lum(b)].sort((p, q) => q - p) as [number, number];
  return (x + 0.05) / (y + 0.05);
};

describe.each(Object.entries(tokens.color))('%s theme contrast (WCAG 2.2 AA)', (_, c) => {
  it.each([
    ['ink', 'bg'], ['ink', 'surface'], ['ink', 'surfaceAlt'], ['ink', 'primarySoft'],
    ['muted', 'bg'], ['muted', 'surface'], ['muted', 'surfaceAlt'],
    ['primary', 'bg'], ['primary', 'surface'], ['primary', 'primarySoft'],
    ['onPrimary', 'primary'], ['onNavy', 'navy'],
    ['success', 'surface'], ['warning', 'surfaceAlt'], ['error', 'surface'], ['error', 'bg'], ['surface', 'error'],
  ] as const)('text %s on %s is at least 4.5:1', (fg, bg) => {
    expect(ratio(c[fg], c[bg])).toBeGreaterThanOrEqual(4.5);
  });
  it('control borders and the focus ring reach 3:1', () => {
    const border = mix(c.muted, c.surface, 0.8); // --control-border in base.css
    expect(ratio(border, c.surface)).toBeGreaterThanOrEqual(3);
    expect(ratio(c.primary, c.surface)).toBeGreaterThanOrEqual(3);
    expect(ratio(c.primary, c.bg)).toBeGreaterThanOrEqual(3);
  });
});
