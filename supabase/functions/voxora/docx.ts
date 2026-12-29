import { unzipSync } from "npm:fflate@0.8.2";

const MAX_XML_BYTES = 5_000_000;
const MAX_TEXT_CHARS = 40_000;

const ENTITIES: Record<string, string> = { lt: "<", gt: ">", quot: '"', apos: "'", amp: "&" };

/**
 * Plain text of a Word document, or `null` when the file is not one. Only the
 * main text part is unpacked, and only up to a fixed size, so a crafted
 * archive cannot exhaust memory. Macros and embedded files are never read.
 */
export function docxText(bytes: Uint8Array): string | null {
  let xml: Uint8Array | undefined;
  try {
    xml = unzipSync(bytes, {
      filter: (file) => file.name === "word/document.xml" && file.originalSize <= MAX_XML_BYTES,
    })["word/document.xml"];
  } catch {
    return null;
  }
  if (!xml || xml.length > MAX_XML_BYTES) return null;
  return new TextDecoder().decode(xml)
    .replace(/<w:tab\b[^>]*>/g, "\t")
    .replace(/<w:br\b[^>]*>|<\/w:p>/g, "\n")
    .replace(/<[^>]+>/g, "")
    .replace(/&(lt|gt|quot|apos|amp);/g, (_, name) => ENTITIES[name])
    .replace(/\n{3,}/g, "\n\n")
    .trim()
    .slice(0, MAX_TEXT_CHARS);
}
