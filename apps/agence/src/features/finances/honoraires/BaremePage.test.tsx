import { screen } from "@testing-library/react";
import { beforeEach, describe, expect, it, vi } from "vitest";
import { renderScreen } from "../../../../test/render";
import { resetNavigation } from "../../../../test/navigation";
import { BaremePage } from "./BaremePage";

vi.mock("next/navigation", async () => (await import("../../../../test/navigation")).navigationMock());

beforeEach(() => {
  resetNavigation();
});

describe("Barème des honoraires", () => {
  it("nomme la prestation annexe de relocation comme la planche", async () => {
    renderScreen(<BaremePage />);
    const field = await screen.findByLabelText("Relocation, % d'un mois de loyer");
    expect(field.getAttribute("placeholder")).toBe("50");
    expect(screen.queryByLabelText(/Mise en location/)).toBeNull();
  });
});
