// scripts/transfer.ts
import hre from "hardhat";
import { createWalletClient, createPublicClient, http, parseEther } from "viem";
import { sepolia } from "viem/chains";
import { privateKeyToAccount } from "viem/accounts";

async function main() {
  // 🔑 Load env variables
  const privateKey = process.env.SEPOLIA_PRIVATE_KEY as `0x${string}`;
  const rpcUrl = process.env.SEPOLIA_RPC_URL as string;

  if (!privateKey || !rpcUrl) {
    throw new Error("Missing SEPOLIA_PRIVATE_KEY or SEPOLIA_RPC_URL in .env");
  }

  // 📌 Create account and clients
  const account = privateKeyToAccount(privateKey);

  const walletClient = createWalletClient({
    account,
    chain: sepolia,
    transport: http(rpcUrl),
  });

  const publicClient = createPublicClient({
    chain: sepolia,
    transport: http(rpcUrl),
  });

  console.log("🚀 Using account:", account.address);

  // -----------------------------
  // 1. Send ETH
  // -----------------------------
  const toAddress = "0x5A53162aBeDD7FB6b1680FD75597a96be004E0B9"; // replace with recipient
  const txHash = await walletClient.sendTransaction({
    to: toAddress as `0x${string}`,
    value: parseEther("0.01"), // send 0.01 ETH
  });

  console.log(`✅ ETH sent! Tx hash: ${txHash}`);

  // -----------------------------
  // 2. Send MockToken (ERC-20)
  // -----------------------------
  const mockTokenAddress = "0x455ab99da697153c6a1c84f8f89ed7885839c1ea"; // replace with your deployed MockToken

  const mockTokenArtifact = await hre.artifacts.readArtifact("MockToken");

  const txHashToken = await walletClient.writeContract({
    address: mockTokenAddress as `0x${string}`,
    abi: mockTokenArtifact.abi,
    functionName: "transfer",
    args: [toAddress, BigInt(100 * 10 ** 18)], // send 100 tokens
  });

  console.log(`✅ MockToken sent! Tx hash: ${txHashToken}`);

  // -----------------------------
  // 3. (Optional) Check recipient's token balance
  // -----------------------------
  const balance: bigint = await publicClient.readContract({
    address: mockTokenAddress as `0x${string}`,
    abi: mockTokenArtifact.abi,
    functionName: "balanceOf",
    args: [toAddress],
  });

  console.log(`📊 Recipient MockToken balance: ${balance / BigInt(1e18)} MUSD`);
}

main().catch((err) => {
  console.error(err);
  process.exitCode = 1;
});
