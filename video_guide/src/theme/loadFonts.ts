import { continueRender, delayRender, staticFile } from 'remotion';

const FONT_WEIGHTS: Array<{ file: string; weight: string }> = [
  { file: 'fonts/Inter-Regular.ttf', weight: '400' },
  { file: 'fonts/Inter-Medium.ttf', weight: '500' },
  { file: 'fonts/Inter-SemiBold.ttf', weight: '600' },
  { file: 'fonts/Inter-Bold.ttf', weight: '700' },
  { file: 'fonts/Inter-ExtraBold.ttf', weight: '800' },
];

let fontsLoaded = false;

export const ensureInterFontsLoaded = (): void => {
  if (fontsLoaded || typeof document === 'undefined' || typeof FontFace === 'undefined') {
    return;
  }
  fontsLoaded = true;
  const handle = delayRender('Loading bundled Inter fonts');

  Promise.all(
    FONT_WEIGHTS.map(async ({ file, weight }) => {
      const face = new FontFace('Inter', `url(${staticFile(file)})`, {
        weight,
        style: 'normal',
      });
      const loaded = await face.load();
      document.fonts.add(loaded);
    }),
  )
    .then(() => continueRender(handle))
    .catch((err) => {
      console.error('Failed to load Inter fonts:', err);
      continueRender(handle);
    });
};
