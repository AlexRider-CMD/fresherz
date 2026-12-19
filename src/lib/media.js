export async function compressImage(file, maxBytes = 100 * 1024) {
  if (!file || !file.type.startsWith("image/")) throw new Error("Choose an image file.");
  const image = await createImageBitmap(file);
  const scale = Math.min(1, 400 / Math.max(image.width, image.height));
  const canvas = document.createElement("canvas");
  canvas.width = Math.max(1, Math.round(image.width * scale));
  canvas.height = Math.max(1, Math.round(image.height * scale));
  const ctx = canvas.getContext("2d");
  ctx.drawImage(image, 0, 0, canvas.width, canvas.height);
  let quality = 0.82;
  let blob = await new Promise(resolve => canvas.toBlob(resolve, "image/webp", quality));
  while (blob && blob.size > maxBytes && quality > 0.35) {
    quality -= 0.1;
    blob = await new Promise(resolve => canvas.toBlob(resolve, "image/webp", quality));
  }
  if (!blob) throw new Error("Could not process this image.");
  if (blob.size > maxBytes) throw new Error("Image is still above 100 KB. Choose a smaller image.");
  return new File([blob], `upload-${Date.now()}.webp`, { type: "image/webp" });
}

export function initials(name = "Fresher") {
  return name.trim().split(/\\s+/).slice(0, 2).map(part => part[0]?.toUpperCase()).join("") || "F";
}