// Expo config plugin: localized Android launcher name.
// Names come from brand.json via app.config.js: the default name for English and every
// other language, and the Swedish name for Swedish devices. iOS uses `locales` in app.config.js.
const { withStringsXml, withDangerousMod, AndroidConfig } = require('expo/config-plugins');
const fs = require('fs');
const path = require('path');

function withLocalizedAppName(config, { defaultName, svName }) {
  const NAMES = { default: defaultName, sv: svName };
  config = withStringsXml(config, (c) => {
    c.modResults = AndroidConfig.Strings.setStringItem(
      [{ $: { name: 'app_name', translatable: 'true' }, _: NAMES.default }],
      c.modResults,
    );
    return c;
  });
  return withDangerousMod(config, [
    'android',
    async (c) => {
      const dir = path.join(c.modRequest.platformProjectRoot, 'app/src/main/res/values-sv');
      fs.mkdirSync(dir, { recursive: true });
      fs.writeFileSync(
        path.join(dir, 'strings.xml'),
        `<?xml version="1.0" encoding="utf-8"?>\n<resources>\n  <string name="app_name">${NAMES.sv}</string>\n</resources>\n`,
      );
      return c;
    },
  ]);
}

module.exports = withLocalizedAppName;
