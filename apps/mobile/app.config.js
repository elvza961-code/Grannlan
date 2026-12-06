// Dynamic layer over app.json. The app's display names live only in brand.json:
// Swedish devices show appNameSv, every other language shows appNameEn.
const brand = require('./brand.json');

const infoPlistNames = (name) => ({ CFBundleDisplayName: name, CFBundleName: name });

module.exports = ({ config }) => ({
  ...config,
  name: brand.appNameEn,
  locales: { sv: infoPlistNames(brand.appNameSv), en: infoPlistNames(brand.appNameEn) },
  plugins: [
    ...(config.plugins ?? []),
    ['./plugins/withLocalizedAppName', { defaultName: brand.appNameEn, svName: brand.appNameSv }],
  ],
});
