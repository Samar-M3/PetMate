import app from "./app.ts";
import env from "./config/env.ts";
import { startRequestExpiryScheduler } from "./modules/matching/matching.expiry.ts";
import { startSlotExpiryScheduler } from "./modules/slots/slots.expiry.ts";
import { shutdownRedis } from "./services/redis.service.ts";

const PORT = env.PORT || 5000;

// Start background task for expiring old connection requests (every 10 minutes)
startRequestExpiryScheduler();

// Start background task for expiring old active slots & downgrading pets (every 1 hour)
startSlotExpiryScheduler();

const server = app.listen(PORT, "0.0.0.0", () => {
  console.log(`🚀 PetMate TypeScript Backend Server running on port ${PORT} [${env.NODE_ENV}]`);
  console.log(`👉 Local: http://localhost:${PORT}/api/health`);
  console.log(`👉 Network (LAN): http://10.10.9.90:${PORT}/api/health`);
  console.log(`👉 Users API: http://localhost:${PORT}/api/users`);
  console.log(`👉 Pets API: http://localhost:${PORT}/api/pets`);
  console.log(`👉 Uploads API: http://localhost:${PORT}/api/uploads`);
});

async function gracefulShutdown(signal: string) {
  console.log(`${signal} received. Shutting down PetMate backend gracefully...`);
  
  // Close Redis connection
  await shutdownRedis();
  
  server.close(() => {
    console.log("HTTP server closed.");
    process.exit(0);
  });

  // Force close after 10 seconds
  setTimeout(() => {
    console.error("Could not close connections in time, forcefully shutting down");
    process.exit(1);
  }, 10000);
}

process.on("SIGINT", () => gracefulShutdown("SIGINT"));
process.on("SIGTERM", () => gracefulShutdown("SIGTERM"));
