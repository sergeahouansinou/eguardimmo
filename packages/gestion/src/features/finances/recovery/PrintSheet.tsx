import type { ReactNode } from 'react';

const PRINT_CSS =
  '@media print{body *{visibility:hidden}[data-print-area],[data-print-area] *{visibility:visible}[data-print-area]{position:absolute;top:0;left:0;width:100%;background:white}}';

export function PrintSheet({ title, children }: { title: string; children: ReactNode }) {
  return (
    <>
      <style>{PRINT_CSS}</style>
      <div data-print-area="" className="flex flex-col gap-3">
        <h2 className="hidden text-block-title text-fg print:block">{title}</h2>
        {children}
      </div>
    </>
  );
}
