import { addMonths, monthLabel, todayIso } from '../../../locataires/kit/dates';

export const currentMonth = (): string => todayIso().slice(0, 7);

export const monthsBack = (count: number): string => addMonths(`${currentMonth()}-01`, -count).slice(0, 7);

export const monthOptions = (length = 12) => Array.from({ length }, (_, index) => ({ value: monthsBack(index), label: monthLabel(monthsBack(index)) }));

export const lowerMonth = (month: string): string => (monthLabel(month).split(' ')[0] ?? '').toLowerCase();
