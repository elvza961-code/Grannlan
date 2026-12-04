// Expo config plugin: localized Android launcher name.
// Default (English and every other language): "Neighborrow". Swedish devices: "Grannlån".
// iOS uses the "locales" key in app.json (see design/brand/README.md).
const { withStringsXml, withDangerousMod, AndroidConfig } = require('expo/config-plugins');
const fs = require('fs');
const path = require('path');

const NAMES = { default: 'Neighborrow', sv: 'Grannlån' };

function withLocalizedAppName(config) {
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
