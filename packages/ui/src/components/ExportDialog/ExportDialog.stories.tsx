import type { Meta, StoryObj } from '@storybook/react-vite';
import { ExportDialog } from './ExportDialog';

const meta = {
  title: 'Composants/ExportDialog',
  component: ExportDialog,
  args: {
    open: true,
    onOpenChange: () => undefined,
    onExport: () => undefined,
    title: 'Exporter les locataires',
    description: 'Choisissez le format, les lignes et les colonnes du fichier.',
    formats: [
      { value: 'csv', label: 'CSV', description: 'Pour un autre logiciel' },
      { value: 'xls', label: 'Excel', description: 'Tableau modifiable', unavailableReason: 'Pas encore disponible' },
    ],
    scopes: [
      { value: 'filter', label: 'Les 3 locataires du filtre « En dette »', count: 3 },
      { value: 'selection', label: 'Les 0 locataire sélectionnés', count: 0 },
      { value: 'all', label: 'Tous les locataires (14)', count: 14 },
    ],
    columns: [
      { value: 'name', label: 'Locataire' },
      { value: 'unit', label: 'Logement et adresse' },
      { value: 'debt', label: 'Dette' },
    ],
  },
} satisfies Meta<typeof ExportDialog>;

export default meta;
type Story = StoryObj<typeof meta>;

export const Defaut: Story = {};
