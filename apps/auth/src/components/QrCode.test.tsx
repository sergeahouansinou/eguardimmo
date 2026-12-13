import { render, screen } from "@testing-library/react";
import { describe, expect, it } from "vitest";
import { QrCode } from "./QrCode";

describe("QrCode", () => {
  it("dessine les modules et le fond avec le rôle de jeton « scan », identique dans les deux thèmes", () => {
    render(<QrCode value="otpauth://totp/eGuardImmo:jeanne@exemple.fr?secret=JBSWY3DPEHPK3PXP" label="QR code de test" />);
    const svg = screen.getByRole("img", { name: "QR code de test" });
    const background = svg.querySelector("rect");
    const modules = svg.querySelector("path");
    expect(background?.getAttribute("class")).toBe("fill-scan");
    expect(modules?.getAttribute("class")).toBe("fill-scan-fg");
    expect(modules?.getAttribute("d")).toMatch(/^M\d+ \d+h1v1h-1z/);
  });
});
