"use client";

import { useActionState, useEffect, useMemo, useRef, useState, useTransition } from "react";
import { useRouter } from "next/navigation";
import Link from "next/link";
import { colors } from "@/lib/theme";
import { createClient } from "@/lib/supabase/client";
import { compressFileInput } from "@/lib/image-utils";
import {
  saveProduct,
  deleteProduct,
  applySupplementsToCategory,
  type ActionState,
  type SupplementBulkState,
} from "@/lib/admin-actions";
import type { AdminCategory, AdminProduct } from "@/data/admin";
import SubmitButton from "@/components/ui/SubmitButton";

const input: React.CSSProperties = {
  width: "100%",
  height: 46,
  border: "1px solid #E4DFDA",
  borderRadius: 13,
  padding: "0 14px",
  font: "500 14px var(--font)",
  color: "#1A1520",
  outline: "none",
  boxSizing: "border-box",
  background: "#fff",
};
const label: React.CSSProperties = {
  display: "block",
  font: "600 12px var(--font)",
  color: "#1A1520",
  margin: "14px 0 7px",
};
const fileInput: React.CSSProperties = {
  ...input,
  height: "auto",
  padding: "10px 12px",
  font: "500 12px var(--font)",
  color: "#5C5560",
};
const sectionCard: React.CSSProperties = {
  margin: "12px 0 0",
  padding: 14,
  borderRadius: 14,
  background: "#F9F7F5",
  border: "1px solid #EFEAE5",
};

// ----------------------------------------------------------------------------
// Petites briques réutilisables (aperçu + suppression d'un média)
// ----------------------------------------------------------------------------

/**
 * Éditeur de liste simple (ingrédients, types au choix) : les valeurs en
 * pastilles avec leur ✕, un champ d'ajout et son bouton de confirmation —
 * plus aucun format « séparé par des virgules » à respecter à la main.
 * Sérialisé dans un champ caché au format d'origine : le parseur serveur
 * ne change pas.
 */
function TagListEditor({
  name,
  values,
  onChange,
  placeholder,
}: {
  name: string;
  values: string[];
  onChange: (next: string[]) => void;
  placeholder: string;
}) {
  const [draft, setDraft] = useState("");
  const add = () => {
    // Un collage « Fraise, Chocolat » reste accepté : il devient plusieurs
    // pastilles d'un coup. Les doublons (à la casse près) sont ignorés.
    const parts = draft.split(",").map((s) => s.trim()).filter(Boolean);
    if (!parts.length) return;
    const next = [...values];
    for (const p of parts) {
      if (!next.some((v) => v.toLowerCase() === p.toLowerCase())) next.push(p);
    }
    onChange(next);
    setDraft("");
  };
  return (
    <div>
      <input type="hidden" name={name} value={values.join(", ")} />
      {values.length > 0 && (
        <div style={{ display: "flex", flexWrap: "wrap", gap: 7, marginBottom: 10 }}>
          {values.map((v, i) => (
            <span key={`${v}-${i}`} style={{ display: "inline-flex", alignItems: "center", gap: 7, padding: "7px 8px 7px 12px", borderRadius: 11, background: "#fff", border: "1px solid #E4DFDA", font: "600 12.5px var(--font)", color: "#1A1520" }}>
              {v}
              <button
                type="button"
                aria-label={`Retirer ${v}`}
                onClick={() => onChange(values.filter((_, j) => j !== i))}
                style={{ width: 20, height: 20, borderRadius: 7, background: "#FFF7F7", color: "#D64545", font: "700 11px var(--font)", display: "grid", placeItems: "center" }}
              >
                ✕
              </button>
            </span>
          ))}
        </div>
      )}
      <div style={{ display: "flex", gap: 8 }}>
        <input
          value={draft}
          onChange={(e) => setDraft(e.target.value)}
          // Entrée = confirmer l'ajout, PAS soumettre le formulaire produit.
          onKeyDown={(e) => {
            if (e.key === "Enter") {
              e.preventDefault();
              add();
            }
          }}
          placeholder={placeholder}
          style={{ ...input, flex: 1 }}
        />
        <button
          type="button"
          onClick={add}
          disabled={!draft.trim()}
          style={{ flex: "none", height: 46, padding: "0 18px", borderRadius: 13, border: "none", background: draft.trim() ? colors.brand : "#F0EDEA", color: draft.trim() ? "#fff" : "#9A9299", font: "700 13px var(--font)", cursor: draft.trim() ? "pointer" : "default" }}
        >
          Ajouter
        </button>
      </div>
    </div>
  );
}

/** Vignette carrée d'un média (photo ou vidéo). Cadre neutre si vide. */
function MediaThumb({ kind, src, size = 44 }: { kind: "image" | "video"; src: string; size?: number }) {
  const box: React.CSSProperties = {
    width: size,
    height: size,
    borderRadius: 10,
    flex: "none",
    overflow: "hidden",
    background: "#ECE8E4",
    display: "flex",
    alignItems: "center",
    justifyContent: "center",
  };
  if (!src)
    return (
      <div style={box}>
        <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="#B0A8AE" strokeWidth="2">
          {kind === "image" ? (
            <>
              <rect x="3" y="3" width="18" height="18" rx="3" />
              <circle cx="9" cy="9" r="1.6" />
              <path d="M21 15l-5-5L5 21" />
            </>
          ) : (
            <>
              <rect x="3" y="5" width="18" height="14" rx="3" />
              <path d="M10 9l5 3-5 3z" />
            </>
          )}
        </svg>
      </div>
    );
  return kind === "image" ? (
    // eslint-disable-next-line @next/next/no-img-element
    <img src={src} alt="" style={{ ...box, objectFit: "cover" }} />
  ) : (
    <div style={{ ...box, position: "relative" }}>
      <video src={src} muted playsInline preload="metadata" style={{ width: "100%", height: "100%", objectFit: "cover" }} />
      <span style={{ position: "absolute", inset: 0, display: "flex", alignItems: "center", justifyContent: "center", background: "rgba(0,0,0,.25)" }}>
        <svg width="14" height="14" viewBox="0 0 24 24" fill="#fff"><path d="M8 5v14l11-7z" /></svg>
      </span>
    </div>
  );
}

/** Bouton rond « retirer » (X) — couleur danger. */
function RemoveButton({ onClick, title = "Retirer" }: { onClick: () => void; title?: string }) {
  return (
    <button
      type="button"
      onClick={onClick}
      aria-label={title}
      title={title}
      style={{
        width: 26,
        height: 26,
        flex: "none",
        borderRadius: "50%",
        border: "none",
        cursor: "pointer",
        background: "#FDECEC",
        display: "flex",
        alignItems: "center",
        justifyContent: "center",
      }}
    >
      <svg width="12" height="12" viewBox="0 0 24 24" fill="none" style={{ stroke: colors.danger }} strokeWidth="2.6" strokeLinecap="round">
        <path d="M6 6l12 12M18 6L6 18" />
      </svg>
    </button>
  );
}

/**
 * Gestionnaire d'une liste de médias (photos OU vidéos) :
 *  - champs URL répétables (ajout / suppression / aperçu),
 *  - input file `multiple` (aperçu + suppression individuelle des fichiers).
 * Les URLs sont soumises sous `urlName`, les fichiers sous `fileName`.
 */
function MediaList({
  kind,
  urlName,
  fileName,
  initial,
}: {
  kind: "image" | "video";
  urlName: string;
  fileName: string;
  initial: string[];
}) {
  const [urls, setUrls] = useState<string[]>(initial);
  const fileRef = useRef<HTMLInputElement>(null);
  const [files, setFiles] = useState<File[]>([]);
  // Téléversement direct des vidéos (voir `uploadVideosNow`).
  const [uploading, setUploading] = useState<string | null>(null);
  const [uploadError, setUploadError] = useState<string | null>(null);

  const previews = useMemo(
    () => files.map((f) => ({ name: f.name, url: URL.createObjectURL(f) })),
    [files],
  );
  useEffect(() => () => previews.forEach((p) => URL.revokeObjectURL(p.url)), [previews]);

  // Les photos sont réduites AVANT d'entrer dans le formulaire : une photo de
  // téléphone (8-12 Mo) tombe à quelques centaines de Ko, l'envoi passe sans
  // buter sur la taille de requête.
  const syncFiles = async () => {
    if (kind === "image") await compressFileInput(fileRef.current);
    setFiles(Array.from(fileRef.current?.files ?? []));
  };

  /**
   * VIDÉOS : téléversement DIRECT navigateur → Supabase Storage, avant même
   * d'enregistrer le produit.
   *
   * Une vidéo de plat pèse des dizaines de Mo. La faire transiter par la
   * Server Action du formulaire saturait la requête et faisait échouer
   * l'enregistrement. Ici, le fichier part directement vers le Storage, et
   * seule l'URL obtenue est soumise avec le formulaire — l'owner voit d'abord
   * l'envoi aboutir, puis confirme l'enregistrement du produit.
   */
  const uploadVideosNow = async () => {
    const input = fileRef.current;
    const list = Array.from(input?.files ?? []);
    if (!list.length) return;

    setUploadError(null);
    const supabase = createClient();

    for (const file of list) {
      setUploading(file.name);
      const ext = (file.name.split(".").pop() || "mp4").toLowerCase();
      const path = `videos/${Date.now()}-${Math.random().toString(36).slice(2, 8)}.${ext}`;
      const { error } = await supabase.storage
        .from("product-media")
        .upload(path, file, { contentType: file.type || "video/mp4", upsert: false });

      if (error) {
        setUploading(null);
        setUploadError(
          /exceeded|too large|size/i.test(error.message)
            ? `« ${file.name} » dépasse la taille autorisée par le Storage. Réduisez la vidéo (ou relevez la limite du bucket dans Supabase → Storage → product-media).`
            : `Envoi impossible : ${error.message}`,
        );
        return;
      }

      const url = supabase.storage.from("product-media").getPublicUrl(path).data.publicUrl;
      setUrls((prev) => [...prev, url]);
    }

    setUploading(null);
    // Le fichier ne doit PAS repartir avec le formulaire : l'URL suffit.
    if (input) input.value = "";
    setFiles([]);
  };
  const removeFile = (idx: number) => {
    if (!fileRef.current) return;
    const dt = new DataTransfer();
    Array.from(fileRef.current.files ?? []).forEach((f, i) => {
      if (i !== idx) dt.items.add(f);
    });
    fileRef.current.files = dt.files; // rebâtit la sélection soumise avec le formulaire
    setFiles(Array.from(dt.files));
  };

  const noun = kind === "image" ? "photo" : "vidéo";

  return (
    <div>
      {/* URLs répétables */}
      <div style={{ display: "flex", flexDirection: "column", gap: 8 }}>
        {urls.map((u, i) => (
          <div key={i} style={{ display: "flex", gap: 8, alignItems: "center" }}>
            <MediaThumb kind={kind} src={u.trim()} size={40} />
            <input
              name={urlName}
              value={u}
              onChange={(e) => setUrls((prev) => prev.map((x, j) => (j === i ? e.target.value : x)))}
              placeholder="https://…"
              style={{ ...input, height: 40 }}
            />
            <RemoveButton onClick={() => setUrls((prev) => prev.filter((_, j) => j !== i))} />
          </div>
        ))}
      </div>

      <button
        type="button"
        onClick={() => setUrls((prev) => [...prev, ""])}
        style={{
          marginTop: urls.length ? 8 : 0,
          height: 38,
          width: "100%",
          borderRadius: 11,
          borderWidth: 1,
          borderStyle: "dashed",
          borderColor: colors.brand,
          background: "transparent",
          color: colors.brand,
          font: "600 12px var(--font)",
          cursor: "pointer",
        }}
      >
        + Ajouter une {noun} par URL
      </button>

      {/* Upload multiple */}
      <label style={{ ...label, margin: "12px 0 6px", color: "#5C5560", fontWeight: 500 }}>
        …ou téléverser {kind === "image" ? "des photos" : "des vidéos"} (plusieurs possibles)
      </label>
      <input
        ref={fileRef}
        // Les vidéos ne transitent PAS par le formulaire (pas de `name`) :
        // elles sont envoyées directement au Storage, puis ajoutées comme URL.
        name={kind === "video" ? undefined : fileName}
        type="file"
        accept={kind === "image" ? "image/*" : "video/*"}
        multiple
        onChange={kind === "video" ? uploadVideosNow : syncFiles}
        disabled={!!uploading}
        style={fileInput}
      />

      {/* Vidéos : retour d'envoi AVANT l'enregistrement du produit */}
      {kind === "video" && uploading && (
        <div style={{ display: "flex", alignItems: "center", gap: 9, marginTop: 10, padding: "10px 12px", borderRadius: 11, background: "#FFF4EE", font: "600 12px var(--font)", color: colors.brand }}>
          <span
            style={{
              width: 14,
              height: 14,
              borderRadius: "50%",
              border: `2px solid ${colors.brand}`,
              borderTopColor: "transparent",
              animation: "loaderSpin .8s linear infinite",
              flex: "none",
            }}
          />
          Envoi de « {uploading} »… ne fermez pas cette page.
        </div>
      )}
      {kind === "video" && uploadError && (
        <div style={{ marginTop: 10, padding: "10px 12px", borderRadius: 11, background: "#FDECEC", font: "500 12px/1.5 var(--font)", color: "#D64545" }}>
          {uploadError}
        </div>
      )}
      {kind === "video" && !uploading && !uploadError && (
        <div style={{ marginTop: 8, font: "500 11.5px var(--font)", color: "#9A9299" }}>
          La vidéo est envoyée dès sa sélection ; enregistrez ensuite le produit pour la publier.
        </div>
      )}

      {/* Aperçus des fichiers en attente — photos uniquement : une vidéo
          téléversée rejoint directement la liste d'URLs ci-dessus. */}
      {kind === "image" && previews.length > 0 && (
        <div style={{ display: "flex", flexWrap: "wrap", gap: 8, marginTop: 10 }}>
          {previews.map((p, i) => (
            <div key={i} style={{ position: "relative" }}>
              <MediaThumb kind={kind} src={p.url} size={52} />
              <div style={{ position: "absolute", top: -8, right: -8 }}>
                <RemoveButton onClick={() => removeFile(i)} title={`Retirer ${p.name}`} />
              </div>
            </div>
          ))}
        </div>
      )}
    </div>
  );
}

/**
 * Création / édition d'un produit. Règle Guesto : pas de produit sans photo de
 * couverture (URL ou fichier uploadé vers Storage) — vérifiée aussi côté action.
 * Plusieurs photos (gallery[]) et plusieurs vidéos (videos[]) sont possibles.
 * Ouvert via /admin/menu?produit=nouveau|<id> ; fermé par navigation.
 */
export default function ProductForm({
  product,
  categories,
  defaultCategoryId,
}: {
  product: AdminProduct | null;
  categories: AdminCategory[];
  defaultCategoryId?: string;
}) {
  const router = useRouter();
  const [state, formAction, pending] = useActionState<ActionState, FormData>(saveProduct, {});

  // Couverture (unique, obligatoire) : URL ou fichier.
  const [coverUrl, setCoverUrl] = useState(product?.imageUrl ?? "");
  // Ingrédients et types au choix : édités en pastilles (TagListEditor),
  // sérialisés en champ caché au format « virgules » d'origine.
  const [ingredients, setIngredients] = useState<string[]>(product?.ingredients ?? []);
  const [variants, setVariants] = useState<string[]>(product?.variants ?? []);
  // Suppléments édités ligne à ligne (nom + prix séparés) : le format texte
  // « Nom:prix, Nom » était une source de fautes de frappe. Sérialisés dans
  // un champ caché au même format — le parseur serveur ne change pas.
  const [supps, setSupps] = useState<{ name: string; price: string }[]>(
    product?.supplements?.map((s) => ({
      name: s.name,
      price: s.price > 0 ? String(s.price) : "",
    })) ?? [],
  );
  // Catégorie CONTRÔLÉE (elle ne l'était pas) : le bouton « appliquer à la
  // catégorie » doit savoir laquelle est sélectionnée À L'INSTANT du clic, pas
  // celle qui était là au premier rendu.
  const [categoryId, setCategoryId] = useState(product?.categoryId ?? defaultCategoryId ?? "");

  /** Suppléments saisis, nettoyés — nom non vide, prix numérique (vide = 0). */
  const suppsValides = supps
    .map((s) => ({ name: s.name.trim(), price: Number(s.price.replace(",", ".")) || 0 }))
    .filter((s) => s.name);

  const [propagation, setPropagation] = useState<SupplementBulkState | null>(null);
  const [propageant, startPropager] = useTransition();

  /** Écrit ces suppléments sur tous les plats de la catégorie sélectionnée. */
  const propager = (liste: { name: string; price: number }[]) => {
    setPropagation(null);
    startPropager(async () => {
      setPropagation(await applySupplementsToCategory(categoryId, liste));
    });
  };

  const coverFileRef = useRef<HTMLInputElement>(null);
  const [coverFile, setCoverFile] = useState<{ name: string; url: string } | null>(null);

  // Valeurs initiales des listes (édition).
  const initialGallery = product?.gallery ?? [];
  const initialVideos = product?.videos.length
    ? product.videos
    : product?.videoUrl
      ? [product.videoUrl]
      : [];

  useEffect(() => {
    if (state.success) router.push("/admin/menu");
  }, [state.success, router]);

  useEffect(() => () => { if (coverFile) URL.revokeObjectURL(coverFile.url); }, [coverFile]);

  const onCoverFile = async () => {
    // Photo principale : réduite avant l'envoi (cf. syncFiles).
    await compressFileInput(coverFileRef.current);
    const f = coverFileRef.current?.files?.[0];
    if (coverFile) URL.revokeObjectURL(coverFile.url);
    setCoverFile(f ? { name: f.name, url: URL.createObjectURL(f) } : null);
  };
  const clearCoverFile = () => {
    if (coverFileRef.current) coverFileRef.current.value = "";
    if (coverFile) URL.revokeObjectURL(coverFile.url);
    setCoverFile(null);
  };

  const coverPreview = coverFile?.url ?? coverUrl.trim();

  return (
    <div style={{ position: "fixed", inset: 0, zIndex: 70, display: "flex", justifyContent: "center", alignItems: "center" }}>
      <Link href="/admin/menu" aria-label="Fermer" style={{ position: "absolute", inset: 0, background: "rgba(23,19,28,.32)" }} />
      <div className="noscroll" style={{ position: "relative", width: 480, maxWidth: "94vw", maxHeight: "92dvh", overflowY: "auto", background: "#fff", borderRadius: 22, boxShadow: "0 30px 70px rgba(23,19,28,.3)", padding: 28, fontFamily: "var(--font)" }}>
        <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between" }}>
          <div style={{ font: "700 19px var(--font)", color: "#1A1520" }}>
            {product ? `Modifier « ${product.name} »` : "Nouveau produit"}
          </div>
          <Link href="/admin/menu" aria-label="Fermer" style={{ width: 32, height: 32, borderRadius: 10, background: "#F5F3F1", display: "flex", alignItems: "center", justifyContent: "center" }}>
            <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="#5C5560" strokeWidth="2.2"><path d="M6 6l12 12M18 6L6 18" /></svg>
          </Link>
        </div>

        <form action={formAction} style={{ marginTop: 12 }}>
          {product && <input type="hidden" name="id" value={product.id} />}

          <label htmlFor="p-name" style={label}>Nom du produit</label>
          <input id="p-name" name="name" required defaultValue={product?.name ?? ""} placeholder="Couscous à l'agneau" style={input} />

          <div style={{ display: "flex", gap: 12 }}>
            <div style={{ flex: 1 }}>
              <label htmlFor="p-price" style={label}>Prix (DT)</label>
              <input id="p-price" name="price" required inputMode="decimal" defaultValue={product ? String(product.price) : ""} placeholder="18,500" style={input} />
            </div>
            <div style={{ flex: 1.4 }}>
              <label htmlFor="p-cat" style={label}>Catégorie</label>
              <select id="p-cat" name="categoryId" value={categoryId} onChange={(e) => setCategoryId(e.target.value)} style={{ ...input, appearance: "none" }}>
                <option value="">Sans catégorie</option>
                {categories.map((c) => (
                  <option key={c.id} value={c.id}>{c.name}</option>
                ))}
              </select>
            </div>
          </div>

          <label htmlFor="p-promo" style={label}>Prix promo (DT, optionnel — place le produit dans « Offres »)</label>
          <input id="p-promo" name="promoPrice" inputMode="decimal" defaultValue={product?.promoPrice != null ? String(product.promoPrice) : ""} placeholder="14,900" style={input} />

          {/* TVA — laissée VIDE dans l'immense majorité des cas : le produit
              suit alors le taux du restaurant (Paramètres → Identité fiscale).
              On ne la renseigne que pour l'exception — une eau minérale et un
              plat cuisiné ne relèvent pas forcément du même taux. */}
          <label htmlFor="p-tva" style={label}>
            TVA (%) — <span style={{ fontWeight: 500, color: "#9A9299" }}>vide = taux du restaurant</span>
          </label>
          <input
            id="p-tva"
            name="tvaTaux"
            inputMode="decimal"
            defaultValue={product?.tvaTaux != null ? String(product.tvaTaux) : ""}
            placeholder="7, 13 ou 19"
            style={input}
          />

          <label htmlFor="p-tagline" style={label}>Accroche (optionnel)</label>
          <input id="p-tagline" name="tagline" defaultValue={product?.tagline ?? ""} placeholder="Le classique du dimanche" style={input} />

          <label htmlFor="p-desc" style={label}>Description</label>
          <textarea id="p-desc" name="description" rows={3} defaultValue={product?.description ?? ""} placeholder="Préparation, accompagnements…" style={{ ...input, height: "auto", padding: "12px 14px", resize: "vertical", fontFamily: "var(--font)" }} />

          {/* section ingrédients — pastilles + bouton « Ajouter » */}
          <div style={sectionCard}>
            <div style={{ font: "700 12px var(--font)", color: "#1A1520", letterSpacing: ".04em" }}>INGRÉDIENTS</div>
            <div style={{ ...label, margin: "10px 0 7px", color: "#5C5560", fontWeight: 500 }}>
              Affichés sur la fiche produit de l&apos;app client. Tapez un ingrédient
              puis confirmez avec <b>Ajouter</b> (ou Entrée).
            </div>
            <TagListEditor
              name="ingredients"
              values={ingredients}
              onChange={setIngredients}
              placeholder="Ex. Semoule"
            />
          </div>

          {/* section types au choix — pastilles + bouton « Ajouter » */}
          <div style={sectionCard}>
            <div style={{ font: "700 12px var(--font)", color: "#1A1520", letterSpacing: ".04em" }}>TYPES AU CHOIX</div>
            <div style={{ ...label, margin: "10px 0 7px", color: "#5C5560", fontWeight: 500 }}>
              Parfums ou déclinaisons au MÊME prix — le client devra en choisir un
              avant d&apos;ajouter au panier (ex. milkshake, glace, jus). Laissez vide
              pour un produit sans déclinaison.
            </div>
            <TagListEditor
              name="variants"
              values={variants}
              onChange={setVariants}
              placeholder="Ex. Fraise"
            />
          </div>

          {/* section suppléments — éditeur ligne à ligne : un nom, un prix,
              rien à taper « au bon format ». Sérialisé en champ caché. */}
          <div style={sectionCard}>
            <div style={{ font: "700 12px var(--font)", color: "#1A1520", letterSpacing: ".04em" }}>SUPPLÉMENTS</div>
            <div style={{ ...label, margin: "10px 0 7px", color: "#5C5560", fontWeight: 500 }}>
              Extras optionnels et cumulables. Prix vide ou 0 = <b>offert</b>.
              Le client coche ce qu&apos;il veut, le prix s&apos;ajoute au produit.
            </div>
            <input
              type="hidden"
              name="supplements"
              value={supps
                .filter((s) => s.name.trim())
                .map((s) => (s.price.trim() ? `${s.name.trim()}:${s.price.trim()}` : s.name.trim()))
                .join(", ")}
            />
            {supps.map((s, i) => (
              <div key={i} style={{ display: "flex", gap: 8, marginBottom: 8 }}>
                <input
                  value={s.name}
                  onChange={(e) => setSupps((cur) => cur.map((x, j) => (j === i ? { ...x, name: e.target.value } : x)))}
                  placeholder="Nom (ex. Nutella)"
                  aria-label={`Nom du supplément ${i + 1}`}
                  style={{ ...input, flex: 1 }}
                />
                <input
                  value={s.price}
                  onChange={(e) => {
                    // Chiffres et séparateur décimal uniquement — la virgule
                    // tapée au clavier tunisien devient un point.
                    const clean = e.target.value.replace(",", ".").replace(/[^0-9.]/g, "");
                    setSupps((cur) => cur.map((x, j) => (j === i ? { ...x, price: clean } : x)));
                  }}
                  placeholder="Prix (DT) — vide = offert"
                  inputMode="decimal"
                  aria-label={`Prix du supplément ${i + 1}`}
                  style={{ ...input, flex: "none", width: 170 }}
                />
                {/* Propager CE supplément à toute la catégorie. Bouton par
                    ligne : une sauce ne concerne pas forcément les mêmes plats
                    qu'un supplément de fromage. */}
                <button
                  type="button"
                  disabled={!s.name.trim() || propageant}
                  onClick={() =>
                    propager([{ name: s.name.trim(), price: Number(s.price.replace(",", ".")) || 0 }])
                  }
                  title={`Ajouter « ${s.name.trim() || "ce supplément"} » à tous les plats de la catégorie`}
                  aria-label={`Appliquer le supplément ${i + 1} à toute la catégorie`}
                  style={{ flex: "none", height: 46, padding: "0 12px", borderRadius: 13, border: "1px solid #DCD6D0", background: "#fff", color: "#5C5560", font: "600 12px var(--font)", cursor: s.name.trim() && !propageant ? "pointer" : "not-allowed", opacity: s.name.trim() && !propageant ? 1 : 0.5, whiteSpace: "nowrap" }}
                >
                  ⤵ Catégorie
                </button>
                <button
                  type="button"
                  onClick={() => setSupps((cur) => cur.filter((_, j) => j !== i))}
                  aria-label="Retirer ce supplément"
                  style={{ flex: "none", width: 46, height: 46, borderRadius: 13, border: "1px solid #F2D8D8", background: "#FFF7F7", color: "#D64545", font: "700 15px var(--font)", cursor: "pointer" }}
                >
                  ✕
                </button>
              </div>
            ))}
            <div style={{ display: "flex", flexWrap: "wrap", gap: 8, alignItems: "center" }}>
              <button
                type="button"
                onClick={() => setSupps((cur) => [...cur, { name: "", price: "" }])}
                style={{ height: 40, padding: "0 14px", borderRadius: 11, border: "1px dashed #D8D2CC", background: "#fff", color: "#5C5560", font: "600 12.5px var(--font)", cursor: "pointer" }}
              >
                + Ajouter un supplément
              </button>
              {/* À partir de deux lignes, le geste « tous d'un coup » vaut la
                  peine : c'est le cas d'une carte de pizzas où l'on pose la
                  même série d'extras partout. */}
              {suppsValides.length > 1 && (
                <button
                  type="button"
                  disabled={propageant}
                  onClick={() => propager(suppsValides)}
                  style={{ height: 40, padding: "0 14px", borderRadius: 11, border: "1px solid #DCD6D0", background: "#fff", color: "#5C5560", font: "600 12.5px var(--font)", cursor: propageant ? "not-allowed" : "pointer", opacity: propageant ? 0.6 : 1 }}
                >
                  ⤵ Appliquer les {suppsValides.length} à toute la catégorie
                </button>
              )}
            </div>
            {propagation && (
              <div
                role="status"
                style={{ marginTop: 10, padding: "10px 13px", borderRadius: 11, font: "600 12.5px/1.5 var(--font)", background: propagation.error ? "#FDECEC" : "#E7F6EC", color: propagation.error ? "#B23B3B" : "#1F7A4C" }}
              >
                {propagation.error ?? propagation.ok}
              </div>
            )}
            <div style={{ ...label, margin: "10px 0 0", color: "#9A9299", fontWeight: 500 }}>
              « Catégorie » ajoute le supplément à <b>tous les plats</b> de la
              catégorie sélectionnée plus haut, sans toucher à ceux qu&apos;ils
              ont déjà. C&apos;est immédiat — inutile d&apos;enregistrer le
              produit avant.
            </div>
          </div>

          {/* ---------- section MÉDIAS ---------- */}
          <div style={{ ...sectionCard, background: "#FFF" }}>
            <div style={{ font: "700 12px var(--font)", color: "#1A1520", letterSpacing: ".04em" }}>MÉDIAS</div>
            <div style={{ font: "500 11px/1.5 var(--font)", color: "#8B8289", marginTop: 4 }}>
              Une photo de couverture est obligatoire. Ajoutez autant de photos et de vidéos que vous voulez, par URL ou par upload.
            </div>

            {/* Couverture (obligatoire) */}
            <label style={{ ...label, margin: "14px 0 7px" }}>Photo de couverture — obligatoire</label>
            <div style={{ display: "flex", gap: 10, alignItems: "center" }}>
              <MediaThumb kind="image" src={coverPreview} size={52} />
              <input
                name="imageUrl"
                value={coverUrl}
                onChange={(e) => setCoverUrl(e.target.value)}
                placeholder="https://… (ou téléversez ci-dessous)"
                style={{ ...input, height: 44 }}
              />
            </div>
            <div style={{ display: "flex", gap: 8, alignItems: "center", marginTop: 8 }}>
              <input
                ref={coverFileRef}
                name="imageFile"
                type="file"
                accept="image/*"
                onChange={onCoverFile}
                style={{ ...fileInput, flex: 1 }}
              />
              {coverFile && <RemoveButton onClick={clearCoverFile} title="Retirer le fichier" />}
            </div>
            {coverFile && (
              <div style={{ font: "500 11px var(--font)", color: "#5C5560", marginTop: 6 }}>
                Le fichier « {coverFile.name} » remplacera l&apos;URL de couverture.
              </div>
            )}

            {/* Photos additionnelles → gallery[] */}
            <div style={{ height: 1, background: "#EFEAE5", margin: "16px 0" }} />
            <label style={{ ...label, margin: "0 0 8px" }}>Photos additionnelles</label>
            <MediaList kind="image" urlName="galleryUrl" fileName="galleryFiles" initial={initialGallery} />

            {/* Vidéos → videos[] */}
            <div style={{ height: 1, background: "#EFEAE5", margin: "16px 0" }} />
            <label style={{ ...label, margin: "0 0 8px" }}>Vidéos (recommandé)</label>
            <MediaList kind="video" urlName="videoUrl" fileName="videoFiles" initial={initialVideos} />
          </div>

          <label htmlFor="p-badge" style={label}>Badge promo (optionnel — met le plat « À la une »)</label>
          <input id="p-badge" name="badge" defaultValue={product?.badge ?? ""} placeholder="-30%, Nouveau, Menu du jour…" style={input} />

          {state.error && (
            <div role="alert" style={{ marginTop: 14, padding: "10px 13px", borderRadius: 11, background: "#FDECEC", font: "500 12px var(--font)", color: colors.danger }}>
              {state.error}
            </div>
          )}

          <button
            type="submit"
            disabled={pending}
            style={{ width: "100%", height: 48, marginTop: 18, borderRadius: 13, border: "none", cursor: pending ? "default" : "pointer", background: colors.brand, color: "#fff", font: "700 14px var(--font)", boxShadow: "0 10px 22px color-mix(in srgb, var(--brand, #F4682E) 30%, transparent)", opacity: pending ? 0.75 : 1 }}
          >
            {pending ? "Enregistrement…" : product ? "Enregistrer les modifications" : "Ajouter au menu"}
          </button>
        </form>

        {product && (
          <form action={deleteProduct} style={{ marginTop: 10 }}>
            <input type="hidden" name="id" value={product.id} />
            <SubmitButton
              danger
              pendingLabel="Suppression…"
              confirmTitle={`Supprimer « ${product.name} » ?`}
              confirm="Le produit disparaît du menu. Les commandes passées le conservent (nom, prix et photo y sont figés) — leur historique n'est pas modifié."
              style={{ width: "100%", height: 44, borderRadius: 13, border: `1px solid ${colors.danger}44`, background: "#fff", color: colors.danger, font: "600 13px var(--font)" }}
            >
              Supprimer définitivement
            </SubmitButton>
            <div style={{ font: "400 11px/1.5 var(--font)", color: "#B0A8AE", textAlign: "center", marginTop: 8 }}>
              Pour retirer le plat du menu sans le perdre, utilisez plutôt l&apos;interrupteur « Actif » — il rejoindra la section Inactifs.
            </div>
          </form>
        )}
      </div>
    </div>
  );
}
