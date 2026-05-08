import { Indexer, MemData } from "@0gfoundation/0g-storage-ts-sdk";
import { ethers } from "ethers";
import "dotenv/config";

const RPC_URL = process.env.OG_RPC_URL || "https://evmrpc-testnet.0g.ai";
const INDEXER_RPC = process.env.OG_INDEXER_RPC || "https://indexer-storage-testnet-turbo.0g.ai";
const PRIVATE_KEY = process.env.PRIVATE_KEY || "";
const AUDIT_CONTRACT = process.env.AUDIT_CONTRACT || "";
const BATCH_INTERVAL_MS = parseInt(process.env.BATCH_INTERVAL_MS || "60000", 10);

const ABI = [
  "event StorageRoot(bytes32 indexed entryId, bytes32 storageHash, uint timestamp)",
  "function getEntry(bytes32) view returns (tuple(bytes32 id, address agent, address target, bytes4 selector, uint256 value, uint256 gasUsed, bool allowed, bytes reason, uint256 timestamp, uint256 blockNumber, bytes signature))",
];

async function main() {
  const provider = new ethers.JsonRpcProvider(RPC_URL);
  const signer = new ethers.Wallet(PRIVATE_KEY, provider);
  const indexer = new Indexer(INDEXER_RPC);
  const audit = new ethers.Contract(AUDIT_CONTRACT, ABI, provider);

  console.log("Bastion Audit Listener started");
  console.log("  Chain RPC:", RPC_URL);
  console.log("  Storage Indexer:", INDEXER_RPC);
  console.log("  Audit Contract:", AUDIT_CONTRACT);
  console.log("  Batch Interval:", BATCH_INTERVAL_MS, "ms\n");

  // Listen for StorageRoot events and batch-upload to 0G Storage
  audit.on("StorageRoot", async (entryId: string, storageHash: string, timestamp: bigint) => {
    try {
      // Fetch full entry from chain
      const entry = await audit.getEntry(entryId);

      const record = JSON.stringify({
        entryId,
        agent: entry.agent,
        target: entry.target,
        selector: entry.selector,
        value: entry.value.toString(),
        gasUsed: entry.gasUsed.toString(),
        allowed: entry.allowed,
        reason: entry.reason,
        timestamp: entry.timestamp.toString(),
        blockNumber: entry.blockNumber.toString(),
        storageHash,
      });

      // Upload to 0G Storage
      const data = new TextEncoder().encode(record);
      const memData = new MemData(data);
      const [tree, treeErr] = await memData.merkleTree();
      if (treeErr) {
        console.error(`Merkle tree error: ${treeErr}`);
        return;
      }

      const [tx, uploadErr] = await indexer.upload(memData, RPC_URL, signer);
      if (uploadErr) {
        console.error(`Upload error: ${uploadErr}`);
        return;
      }

      const rootHash = "rootHash" in tx ? tx.rootHash : "";
      console.log(
        `[${new Date(timestamp).toISOString()}] Stored entry ${entryId.slice(0, 10)}... -> root: ${rootHash}`,
      );
    } catch (err) {
      console.error(`Error processing entry ${entryId}:`, err);
    }
  });

  // Keep alive
  process.on("SIGINT", () => {
    console.log("\nShutting down...");
    audit.removeAllListeners();
    process.exit(0);
  });
}

main().catch(console.error);
