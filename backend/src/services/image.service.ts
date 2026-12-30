import cloudinary from "../config/cloudinary.ts";
import env from "../config/env.ts";
import { AppError } from "../middleware/errorHandler.ts";

export interface UploadImageResult {
  imageUrl: string;
  imagePublicId: string;
  width?: number;
  height?: number;
  format?: string;
  bytes?: number;
}

export interface ImageOptimizationOptions {
  /** Auto-select best format (WebP, AVIF, etc.) */
  autoFormat?: boolean;
  /** Quality: auto, or 1-100 */
  quality?: "auto" | "auto:best" | "auto:good" | "auto:eco" | "auto:low" | number;
  /** Maximum width */
  maxWidth?: number;
  /** Maximum height */
  maxHeight?: number;
  /** Crop mode */
  crop?: "fill" | "scale" | "fit" | "limit" | "pad" | "crop" | "thumb";
  /** Gravity for crop */
  gravity?: "auto" | "face" | "faces" | "center" | "north" | "south" | "east" | "west";
  /** Background color for padding */
  background?: string;
}

/**
 * Build Cloudinary transformation string from options
 */
function buildTransformation(options: ImageOptimizationOptions = {}): string {
  const transformations: string[] = [];

  if (options.autoFormat !== false) {
    transformations.push("f_auto");
  }

  if (options.quality !== undefined) {
    const q = typeof options.quality === "number" ? `q_${options.quality}` : `q_${options.quality}`;
    transformations.push(q);
  }

  if (options.maxWidth) {
    transformations.push(`w_${options.maxWidth}`);
  }

  if (options.maxHeight) {
    transformations.push(`h_${options.maxHeight}`);
  }

  if (options.crop) {
    transformations.push(`c_${options.crop}`);
  }

  if (options.gravity) {
    transformations.push(`g_${options.gravity}`);
  }

  if (options.background) {
    transformations.push(`b_${options.background}`);
  }

  return transformations.join(",");
}

/**
 * Uploads an in-memory image buffer to Cloudinary using upload_stream.
 * Ensures https secure_url and tracks public_id.
 * Supports on-the-fly optimization transformations.
 */
export const uploadImage = (
  buffer: Buffer,
  subFolder: "users" | "pets" | "vet_records" | string,
  publicId?: string,
  isPrivate = false,
  optimization?: ImageOptimizationOptions
): Promise<UploadImageResult> => {
  return new Promise((resolve, reject) => {
    const environment = env.NODE_ENV || "development";
    const folder = `petmate-${environment}/${subFolder}`;

    const options: Record<string, unknown> = {
      folder,
      resource_type: "image",
      ...(isPrivate ? { type: "authenticated" } : {}),
    };

    if (publicId) {
      options.public_id = publicId;
      options.overwrite = true;
      options.invalidate = true;
    }

    // Add eager transformations for optimized variants
    if (optimization) {
      const transformation = buildTransformation(optimization);
      if (transformation) {
        options.eager = [
          transformation,
          // Also generate a thumbnail variant
          `c_fill,w_400,h_400,f_auto,q_auto`,
        ];
        options.eager_async = true;
        options.eager_notification_url = `${env.BACKEND_URL || "http://localhost:5000"}/api/uploads/cloudinary-notification`;
      }
    }

    const uploadStream = cloudinary.uploader.upload_stream(
      options,
      (error, result) => {
        if (error || !result) {
          console.error(
            "[ImageService] Cloudinary upload_stream error:",
            error?.message || "Unknown Cloudinary error"
          );
          return reject(
            new AppError(
              "Failed to process image upload. Please verify your storage credentials.",
              500
            )
          );
        }

        resolve({
          imageUrl: result.secure_url,
          imagePublicId: result.public_id,
          width: result.width,
          height: result.height,
          format: result.format,
          bytes: result.bytes,
        });
      }
    );

    uploadStream.end(buffer);
  });
};

/**
 * Deletes an image asset from Cloudinary and invalidates CDN caches.
 */
export const deleteImage = async (publicId?: string | null): Promise<boolean> => {
  if (!publicId || publicId.trim() === "") return false;

  try {
    const result = await cloudinary.uploader.destroy(publicId, {
      invalidate: true,
      resource_type: "image",
    });
    return result.result === "ok";
  } catch (error) {
    console.error(`[ImageService] Error deleting asset '${publicId}':`, error);
    return false;
  }
};
