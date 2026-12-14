import { screen, waitFor, within } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import type { ReactNode } from "react";
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import { BailFormApiScreen } from "@/features/gestion/screens";
import { renderScreen, reporting, responses, stubApi } from "../testing/harness";

const UNIT = responses.unit.data.unit.id;
const TENANT = "01934f6e-0000-7000-8000-000000000b01";
const SOURCE = "01934f6e-0000-7000-8000-000000000b02";

const shared = vi.hoisted(() => ({
  search: "",
  push: vi.fn(),
  create: vi.fn(),
}));

// Les hooks partagés sont déjà éprouvés dans packages/gestion : seul le branchement de l'écran est vérifié ici.
vi.mock("@eguardimmo/gestion", async (importOriginal) => {
  const original = await importOriginal<typeof import("@eguardimmo/gestion")>();
  const loaded = <T,>(data: T) => () => ({ data, isError: false, isPending: false });
  return {
    ...original,
    useUnits: loaded([{ id: "01934f6e-0000-7000-8000-000000000101", label: "LOT-3832", building: "Résidence Rossi", vacant: false }]),
    useTenants: loaded([{ id: "01934f6e-0000-7000-8000-000000000b01", kind: "particulier", firstName: "Lina", lastName: "Morel", companyName: "", status: "actif" }]),
    useLeases: loaded([
      {
        id: "01934f6e-0000-7000-8000-000000000b02",
        reference: "BL-2025-0007",
        unitId: "01934f6e-0000-7000-8000-000000000999",
        tenantIds: [],
        furnished: true,
        durationMonths: 12,
        start: "2025-01-01",
        end: "2025-12-31",
        currency: "EUR",
        rent: 81000,
        charges: 4500,
        deposit: 81000,
        dueDay: 3,
        paymentMethod: "carte",
        note: "Garant validé",
        status: "termine",
        archived: false,
      },
    ]),
    useCreateLease: () => ({ mutateAsync: shared.create, isPending: false }),
    useUpdateLease: () => ({ mutateAsync: vi.fn(), isPending: false }),
  };
});

vi.mock("@/lib/env", () => ({
  dataSource: "api",
  apiEnv: () => ({ NEXT_PUBLIC_API_URL: "https://api.test", NEXT_PUBLIC_AUTH_URL: "https://auth.test", NEXT_PUBLIC_DATA_SOURCE: "api" }),
}));

vi.mock("next/link", () => ({
  default: ({ href, children, ...props }: { href: string; children?: ReactNode }) => (
    <a href={href} {...props}>
      {children}
    </a>
  ),
}));

vi.mock("next/navigation", () => ({
  useRouter: () => ({ push: shared.push, replace: vi.fn(), back: vi.fn(), prefetch: vi.fn() }),
  useSearchParams: () => new URLSearchParams(shared.search),
  usePathname: () => "/baux/nouveau",
}));

const unitRoutes = { [reporting(`/portfolio/${UNIT}`)]: { body: responses.unit } };

const user = () => userEvent.setup({ advanceTimers: vi.advanceTimersByTime });

beforeEach(() => {
  vi.useFakeTimers({ toFake: ["Date"] });
  vi.setSystemTime(new Date("2026-11-16T10:00:00"));
  shared.search = "";
  shared.push.mockReset();
  shared.create.mockReset();
  shared.create.mockResolvedValue({ id: SOURCE, reference: "BL-2026-0009" });
});

afterEach(() => {
  vi.useRealTimers();
  vi.unstubAllGlobals();
});

describe("nouveau bail connecté", () => {
  it("préremplit le lot et le locataire, annonce le mandat et crée le bail", async () => {
    shared.search = `bien=${UNIT}&locataire=${TENANT}&debut=2027-01-01`;
    stubApi(unitRoutes);

    renderScreen(<BailFormApiScreen />);

    expect(await screen.findByText(/Le bail est rattaché au mandat M-2026-43014/)).toBeTruthy();
    expect(screen.getByRole("region", { name: "Honoraires du mandat" }).textContent).toContain("Taux");
    await user().type(screen.getByLabelText("Loyer hors charges, € *"), "650");
    await user().type(screen.getByLabelText("Provisions pour charges, € *"), "50");
    await user().type(screen.getByLabelText("Dépôt de garantie, € *"), "650");
    await user().click(screen.getByRole("button", { name: "Créer le bail" }));

    await waitFor(() => {
      expect(shared.create).toHaveBeenCalledTimes(1);
    });
    expect(shared.create.mock.calls[0]?.[0]).toMatchObject({ unitId: UNIT, tenantIds: [TENANT], start: "2027-01-01", rent: "650", charges: "50", deposit: "650", asDraft: false });
    await waitFor(() => {
      expect(shared.push).toHaveBeenCalledWith(`/baux/${SOURCE}`);
    });
  });

  it("n'envoie rien tant que les champs obligatoires manquent", async () => {
    stubApi();

    renderScreen(<BailFormApiScreen />);
    await user().click(await screen.findByRole("button", { name: "Créer le bail" }));

    expect(screen.getAllByRole("alert").length).toBeGreaterThan(0);
    expect(shared.create).not.toHaveBeenCalled();
  });

  it("reprend les conditions d'un bail dupliqué", async () => {
    stubApi();

    renderScreen(<BailFormApiScreen />);
    await user().click(await screen.findByRole("combobox", { name: /Remplir plus vite/ }));
    await user().click(await screen.findByRole("option", { name: "BL-2025-0007" }));

    expect(screen.getByLabelText<HTMLInputElement>("Loyer hors charges, € *").value.replace(",", ".")).toBe("810");
    expect(within(screen.getByRole("region", { name: "Récapitulatif" })).getByText("Loyer charges comprises").parentElement?.textContent).toContain("855");
  });
});
