/** Currency shown in the design is `$` with two decimals. */
export const price = (value: number): string => `$${value.toFixed(2)}`;

export const rating = (value: number): string => value.toFixed(1);

export const points = (value: number): string =>
  value.toLocaleString("en-US");
