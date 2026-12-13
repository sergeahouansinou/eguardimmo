import { encodeQr } from "@/lib/qr";

const QUIET_ZONE = 4;

export function QrCode({ value, label }: { value: string; label: string }) {
  const modules = encodeQr(value);
  const size = modules.length + QUIET_ZONE * 2;
  const path = modules
    .flatMap((row, y) => row.map((dark, x) => (dark ? `M${String(x + QUIET_ZONE)} ${String(y + QUIET_ZONE)}h1v1h-1z` : "")))
    .join("");
  return (
    <svg
      role="img"
      aria-label={label}
      viewBox={`0 0 ${String(size)} ${String(size)}`}
      shapeRendering="crispEdges"
      className="size-40 shrink-0 rounded-md border border-line"
    >
      <rect width={size} height={size} className="fill-scan" />
      <path d={path} className="fill-scan-fg" />
    </svg>
  );
}
