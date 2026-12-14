import { addDays, addMonths } from '../../locataires/kit/dates';

export const monthRange = (month: string): { from: string; to: string } => ({ from: `${month}-01`, to: addDays(addMonths(`${month}-01`, 1), -1) });
