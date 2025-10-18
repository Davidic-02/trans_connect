module.exports = {
  root: true,
  env: {
    es6: true,
    node: true,
  },
  extends: [
    "eslint:recommended",
  ],
  parserOptions: {
    ecmaVersion: 2018,
    sourceType: "module",
  },
  rules: {
    "quotes": ["error", "double"],
    "max-len": ["error", {"code": 100, "ignoreUrls": true}],
    "indent": ["error", 2],
    "comma-dangle": ["error", "always-multiline"],
    "object-curly-spacing": ["error", "never"],
    "arrow-parens": ["error", "always"],
    "no-constant-condition": ["error", {"checkLoops": false}],
  },
};