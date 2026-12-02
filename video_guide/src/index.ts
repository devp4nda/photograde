import { registerRoot } from 'remotion';
import { RemotionRoot } from './Root';
import { ensureInterFontsLoaded } from './theme/loadFonts';

ensureInterFontsLoaded();
registerRoot(RemotionRoot);
