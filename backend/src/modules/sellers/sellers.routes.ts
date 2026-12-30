import { Router } from "express";
import {
  register,
  getStatus,
  resubmit,
  requestPasswordReset,
  getDashboard,
  createProduct,
  getProducts,
  getProductById,
  updateProduct,
  deleteProduct,
  updateStock,
  toggleStatus,
  getOrders,
  getOrderDetail,
  updateOrderStatus,
} from "./sellers.controller.ts";
import {
  authenticateFirebase,
  requireInitializedUser,
} from "../../middleware/auth.middleware.ts";
import { requireApprovedSeller } from "./sellers.middleware.ts";
import { uploadImage } from "../uploads/uploads.controller.ts";
import { handleSingleImageUpload } from "../../middleware/upload.middleware.ts";
import { cacheMiddlewares } from "../../middleware/cache.middleware.ts";

const router = Router();

// Public endpoints
router.post("/register", register);
router.post("/forgot-password", requestPasswordReset);
router.post("/upload-document", handleSingleImageUpload("image"), uploadImage);

// Authenticated seller endpoints
router.get("/status", authenticateFirebase, requireInitializedUser, getStatus);
router.get("/me", authenticateFirebase, requireInitializedUser, getStatus);
router.put("/resubmit", authenticateFirebase, requireInitializedUser, resubmit);
router.patch("/resubmit", authenticateFirebase, requireInitializedUser, resubmit);

// Protected dashboard (approved sellers only)
router.get(
  "/dashboard",
  authenticateFirebase,
  requireInitializedUser,
  requireApprovedSeller,
  cacheMiddlewares.seller,
  getDashboard
);

// Protected seller product management (approved sellers only)
router.post(
  "/products",
  authenticateFirebase,
  requireInitializedUser,
  requireApprovedSeller,
  createProduct
);
router.get(
  "/products",
  authenticateFirebase,
  requireInitializedUser,
  requireApprovedSeller,
  cacheMiddlewares.seller,
  getProducts
);
router.get(
  "/products/:id",
  authenticateFirebase,
  requireInitializedUser,
  requireApprovedSeller,
  cacheMiddlewares.seller,
  getProductById
);
router.patch(
  "/products/:id",
  authenticateFirebase,
  requireInitializedUser,
  requireApprovedSeller,
  updateProduct
);
router.delete(
  "/products/:id",
  authenticateFirebase,
  requireInitializedUser,
  requireApprovedSeller,
  deleteProduct
);
router.patch(
  "/products/:id/stock",
  authenticateFirebase,
  requireInitializedUser,
  requireApprovedSeller,
  updateStock
);
router.patch(
  "/products/:id/status",
  authenticateFirebase,
  requireInitializedUser,
  requireApprovedSeller,
  toggleStatus
);

// Protected seller order management (approved sellers only)
router.get(
  "/orders",
  authenticateFirebase,
  requireInitializedUser,
  requireApprovedSeller,
  getOrders
);
router.get(
  "/orders/:id",
  authenticateFirebase,
  requireInitializedUser,
  requireApprovedSeller,
  getOrderDetail
);
router.patch(
  "/orders/:id/status",
  authenticateFirebase,
  requireInitializedUser,
  requireApprovedSeller,
  updateOrderStatus
);

export default router;
