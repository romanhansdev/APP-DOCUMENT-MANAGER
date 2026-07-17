import tseslint from 'typescript-eslint';

export default [
  {
    ignores: ['dist/**'],
  },
  ...tseslint.config({
    files: ['src/**/*.ts'],
    extends: [tseslint.configs.recommended],
  }),
];
