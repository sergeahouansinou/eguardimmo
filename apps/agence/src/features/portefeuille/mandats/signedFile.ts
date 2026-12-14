import { MANDATE_FILE_RULES } from "../mandateFiles";
import type { FileRules } from "@/features/shared/files";

export const SIGNED_MANDATE_FILE_RULES: FileRules = { ...MANDATE_FILE_RULES, extensions: ["pdf"], mimeTypes: ["application/pdf"] };
