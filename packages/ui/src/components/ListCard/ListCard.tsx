'use client';

import type { ComponentProps, ReactNode } from 'react';
import { cx } from '../../lib/cx';
import { Tab, TabList, TabPanel, Tabs } from '../Tabs/Tabs';

export function ListCard({ className, ...props }: ComponentProps<'section'> & { 'aria-label': string }) {
  return <section {...props} className={cx('flex min-w-0 flex-col rounded-lg border border-line bg-surface', className)} />;
}

export interface ListTab {
  value: string;
  label: string;
  count?: number | undefined;
}

export interface ListTabsProps {
  label: string;
  tabs: readonly ListTab[];
  value: string;
  onValueChange: (value: string) => void;
  end?: ReactNode;
  children: ReactNode;
}

export function ListTabs({ label, tabs, value, onValueChange, end, children }: ListTabsProps) {
  return (
    <Tabs value={value} defaultValue={value} onValueChange={onValueChange} className="gap-0!">
      <div className="flex min-w-0 flex-wrap items-center justify-between gap-x-3 border-b border-line px-3">
        <TabList aria-label={label} className="max-w-full border-b-0!">
          {tabs.map((tab) => (
            <Tab key={tab.value} value={tab.value} {...(tab.count === undefined ? {} : { count: tab.count })} className="py-2.5!">
              {tab.label}
            </Tab>
          ))}
        </TabList>
        {end ? <div className="flex min-h-10 min-w-0 max-w-full flex-wrap items-center gap-2">{end}</div> : null}
      </div>
      <TabPanel value={value} className="flex min-w-0 flex-col">
        {children}
      </TabPanel>
    </Tabs>
  );
}
