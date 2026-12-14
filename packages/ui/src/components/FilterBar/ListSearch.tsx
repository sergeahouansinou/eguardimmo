'use client';

import { ChevronDown, Search } from 'lucide-react';
import { Icon } from '../Icon/Icon';
import { Menu, MenuContent, MenuRadioGroup, MenuRadioItem, MenuTrigger } from '../Menu/Menu';

export interface ListSearchProps {
  label: string;
  placeholder: string;
  value: string;
  onChange: (value: string) => void;
  fields?: readonly { value: string; label: string }[];
  field?: string;
  onFieldChange?: (field: string) => void;
}

export function ListSearch({ label, placeholder, value, onChange, fields, field, onFieldChange }: ListSearchProps) {
  const current = fields?.find((candidate) => candidate.value === field) ?? fields?.[0];
  return (
    <div className="flex h-10 min-w-60 flex-[1_1_100%] items-center overflow-hidden rounded-md border border-line-control bg-surface focus-within:border-focus focus-within:outline-2 focus-within:-outline-offset-1 focus-within:outline-focus md:flex-[0_1_380px]">
      <Icon icon={Search} size={20} className="ml-2.5 shrink-0 text-fg-muted" />
      <input
        type="search"
        aria-label={label}
        placeholder={placeholder}
        value={value}
        onChange={(event) => { onChange(event.target.value); }}
        className="h-full min-w-0 flex-1 bg-transparent px-2 text-body text-fg outline-none placeholder:text-fg-placeholder"
      />
      {fields && current && onFieldChange ? (
        <Menu>
          <MenuTrigger className="inline-flex h-full shrink-0 items-center gap-1 border-l border-line bg-page px-2.5 text-[13px] leading-5 font-medium whitespace-nowrap text-fg-muted focus-visible:outline-2 focus-visible:-outline-offset-2 focus-visible:outline-focus">
            {`Dans : ${current.label}`}
            <Icon icon={ChevronDown} size={14} />
          </MenuTrigger>
          <MenuContent>
            <MenuRadioGroup value={current.value} onValueChange={onFieldChange}>
              {fields.map((option) => (
                <MenuRadioItem key={option.value} value={option.value}>
                  {option.label}
                </MenuRadioItem>
              ))}
            </MenuRadioGroup>
          </MenuContent>
        </Menu>
      ) : null}
    </div>
  );
}
