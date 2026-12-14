import { cx } from '../../lib/cx';

export const navFocus = 'focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-nav-active';

export const itemBase = cx(
  'relative flex h-[34px] w-full items-center gap-2.5 rounded-md pr-2 pl-2.5 text-body-strong whitespace-nowrap',
  navFocus,
);

export const activeBar =
  "before:absolute before:top-2 before:bottom-2 before:-left-2 before:w-[3px] before:rounded-r-[3px] before:bg-nav-active before:content-['']";
