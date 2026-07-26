"use client";

/**
 * Réduction d'image côté navigateur AVANT l'envoi au serveur.
 *
 * Les photos prises au téléphone pèsent 3 à 12 Mo pour une définition très
 * supérieure à ce que l'app affiche. Les réduire ici :
 *   - évite de saturer le corps des Server Actions,
 *   - rend l'envoi quasi instantané, même en 4G,
 *   - allège le Storage et le chargement des pages côté client.
 *
 * En cas d'échec (format exotique, canvas indisponible), on renvoie le fichier
 * d'origine : mieux vaut un envoi lourd qu'un envoi impossible.
 */
export async function downscaleImage(
  file: File,
  { maxSide = 1600, quality = 0.85 }: { maxSide?: number; quality?: number } = {},
): Promise<File> {
  // Ne s'applique qu'aux images : une vidéo passe telle quelle.
  if (!file.type.startsWith("image/")) return file;
  // Les GIF/SVG perdraient leur animation / leur nature vectorielle.
  if (file.type === "image/gif" || file.type === "image/svg+xml") return file;

  try {
    const bitmap = await createImageBitmap(file);
    const scale = Math.min(1, maxSide / Math.max(bitmap.width, bitmap.height));

    // Déjà petite ET légère : inutile de la ré-encoder (perte de qualité).
    if (scale === 1 && file.size < 500_000) {
      bitmap.close?.();
      return file;
    }

    const canvas = document.createElement("canvas");
    canvas.width = Math.max(1, Math.round(bitmap.width * scale));
    canvas.height = Math.max(1, Math.round(bitmap.height * scale));

    const ctx = canvas.getContext("2d");
    if (!ctx) return file;
    ctx.drawImage(bitmap, 0, 0, canvas.width, canvas.height);
    bitmap.close?.();

    const blob = await new Promise<Blob | null>((resolve) =>
      canvas.toBlob(resolve, "image/jpeg", quality),
    );
    if (!blob || blob.size >= file.size) return file; // aucun gain → on garde l'original

    return new File([blob], file.name.replace(/\.\w+$/, "") + ".jpg", {
      type: "image/jpeg",
      lastModified: Date.now(),
    });
  } catch {
    return file;
  }
}

/** Applique `downscaleImage` à une liste de fichiers (photos multiples). */
export async function downscaleImages(
  files: File[],
  options?: { maxSide?: number; quality?: number },
): Promise<File[]> {
  return Promise.all(files.map((f) => downscaleImage(f, options)));
}

/**
 * Remplace le contenu d'un `<input type="file">` par des fichiers compressés.
 * Passe par un DataTransfer : c'est la seule façon d'écrire dans `input.files`,
 * et cela garde le fichier attaché au formulaire natif qui sera soumis.
 */
export async function compressFileInput(
  input: HTMLInputElement | null,
  options?: { maxSide?: number; quality?: number },
): Promise<void> {
  if (!input?.files?.length) return;
  const originals = Array.from(input.files);
  const compressed = await downscaleImages(originals, options);

  const dt = new DataTransfer();
  for (const f of compressed) dt.items.add(f);
  input.files = dt.files;
}
