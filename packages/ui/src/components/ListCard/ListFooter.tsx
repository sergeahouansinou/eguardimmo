'use client';

import { ChevronLeft, ChevronRight } from 'lucide-react';
import { IconButton } from '../IconButton/IconButton';
import { Select } from '../Select/Select';
import { Tooltip } from '../Tooltip/Tooltip';

export interface ListFooterProps {
  summary: string;
  pageSize?: number;
  pageSizes?: readonly number[];
  onPageSizeChange?: (size: number) => void;
  page?: number;
  hasPrevious: boolean;
  hasNext: boolean;
  onPrevious: () => void;
  onNext: () => void;
}

export function ListFooter({ summary, pageSize, pageSizes = [25, 50, 100], onPageSizeChange, page, hasPrevious, hasNext, onPrevious, onNext }: ListFooterProps) {
  return (
    <div className="flex flex-wrap items-center justify-between gap-3 border-t border-line px-4 py-2.5 text-[13px] leading-5 text-fg-muted">
      <span aria-live="polite">{summary}</span>
      {pageSize !== undefined && onPageSizeChange ? (
        <span className="flex items-center gap-2">
          <span aria-hidden="true">Lignes par page</span>
          <Select
            label="Lignes par page"
            hideLabel
            placeholder="Choisir"
            options={pageSizes.map((size) => ({ value: String(size), label: String(size) }))}
            value={String(pageSize)}
            onValueChange={(value) => { onPageSizeChange(Number(value)); }}
            className="w-20"
          />
        </span>
      ) : null}
      <nav aria-label="Pagination" className="flex items-center gap-1">
        <Tooltip content="Page précédente">
          <IconButton label="Page précédente" icon={ChevronLeft} disabled={!hasPrevious} onClick={onPrevious} />
        </Tooltip>
        {page === undefined ? null : (
          <span aria-current="page" className="inline-flex h-8 min-w-8 items-center justify-center rounded-md border border-action bg-action-subtle px-2 font-semibold text-action-on-subtle tabular-nums">
            {page}
          </span>
        )}
        <Tooltip content="Page suivante">
          <IconButton label="Page suivante" icon={ChevronRight} disabled={!hasNext} onClick={onNext} />
        </Tooltip>
      </nav>
    </div>
  );
}
