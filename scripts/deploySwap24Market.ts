// scripts/deploySwap24Market.ts
import hre from "hardhat";
import { createWalletClient, createPublicClient, http } from "viem";
import { privateKeyToAccount } from "viem/accounts";
import { sepolia } from "viem/chains";

async function main() {
  const privateKey = process.env.SEPOLIA_PRIVATE_KEY as `0x${string}`;
  const rpcUrl = process.env.SEPOLIA_RPC_URL as string;

  if (!privateKey || !rpcUrl) {
    throw new Error("❌ Missing SEPOLIA_PRIVATE_KEY or SEPOLIA_RPC_URL in .env");
  }

  const account = privateKeyToAccount(privateKey);

  // ✅ Create clients
  const walletClient = createWalletClient({
    account,
    chain: sepolia,
    transport: http(rpcUrl),
  });

  const publicClient = createPublicClient({
    chain: sepolia,
    transport: http(rpcUrl),
  });

  // ✅ Read compiled artifact
  const artifact = await hre.artifacts.readArtifact("Swap24Market");

  console.log("🚀 Deploying Swap24Market contract...");

  // ✅ Deploy contract (add `args: []` even if no constructor args)
  const hash = await walletClient.deployContract({
    abi: artifact.abi,
    bytecode: artifact.bytecode as `0x${string}`,
    args: [], // 👈 required, even if empty
  });

  console.log("📦 Deployment transaction hash:", hash);

  // ✅ Wait for deployment to complete
  const receipt = await publicClient.waitForTransactionReceipt({ hash });

  console.log("✅ Swap24Market deployed to:", receipt.contractAddress);
}

main().catch((err) => {
  console.error("❌ Deployment failed:", err);
  process.exitCode = 1;
});
