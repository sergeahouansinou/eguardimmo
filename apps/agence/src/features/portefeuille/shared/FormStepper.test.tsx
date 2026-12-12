import { render, screen } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { afterEach, describe, expect, it, vi } from "vitest";
import { FormStepper, StepAnchor } from "./FormStepper";
import { RequiredFieldsCount, countFilled, requiredFieldsLabel } from "./RequiredFieldsCount";

afterEach(() => {
  vi.restoreAllMocks();
});

describe("FormStepper", () => {
  const steps = [
    { id: "identite", label: "Identité", done: true },
    { id: "contact", label: "Coordonnées", done: false },
    { id: "pieces", label: "Pièces" },
  ];

  it("numérote les sections non renseignées et marque les sections renseignées", () => {
    render(<FormStepper steps={steps} />);
    const nav = screen.getByRole("navigation", { name: "Aller à une section du formulaire" });
    expect(nav.textContent).toContain("Aller à");
    expect(screen.getByRole("button", { name: "Identité, renseignée" })).toBeTruthy();
    expect(screen.getByRole("button", { name: /Coordonnées/ }).textContent).toBe("2Coordonnées");
    expect(screen.getByRole("button", { name: /Pièces/ }).textContent).toBe("3Pièces");
    expect(screen.getByRole("button", { name: /Identité/ }).textContent).not.toMatch(/\d/);
  });

  it("fait défiler jusqu'à la section choisie", async () => {
    const user = userEvent.setup();
    const scroll = vi.spyOn(Element.prototype, "scrollIntoView");
    render(
      <>
        <FormStepper steps={steps} />
        <StepAnchor id="contact">
          <p>Section coordonnées</p>
        </StepAnchor>
      </>,
    );
    await user.click(screen.getByRole("button", { name: /Coordonnées/ }));
    expect(scroll).toHaveBeenCalledTimes(1);
    expect(scroll.mock.contexts[0]).toBe(document.getElementById("etape-contact"));
  });
});

describe("champs obligatoires remplis", () => {
  it("accorde le libellé avec le nombre de champs", () => {
    expect(requiredFieldsLabel(3, 5)).toBe("3 champs obligatoires sur 5 remplis");
    expect(requiredFieldsLabel(1, 2)).toBe("1 champ obligatoire sur 2 remplis");
    expect(requiredFieldsLabel(0, 5)).toBe("0 champ obligatoire sur 5 remplis");
    expect(requiredFieldsLabel(1, 1)).toBe("1 champ obligatoire sur 1 rempli");
  });

  it("compte les champs vrais", () => {
    expect(countFilled([true, false, true, true, false])).toEqual({ filled: 3, total: 5 });
  });

  it("affiche le décompte", () => {
    render(<RequiredFieldsCount fields={[true, true, false]} />);
    expect(screen.getByText("2 champs obligatoires sur 3 remplis")).toBeTruthy();
  });
});
