import hre from "hardhat";
import { createWalletClient, http, getContractAddress } from "viem";
import { privateKeyToAccount } from "viem/accounts";
import { sepolia } from "viem/chains";

async function main() {
  // Get private key from env
  const privateKey = process.env.SEPOLIA_PRIVATE_KEY;
  if (!privateKey) throw new Error("SEPOLIA_PRIVATE_KEY not set in .env");

  // Get RPC URL from env
  const rpcUrl = process.env.SEPOLIA_RPC_URL;
  if (!rpcUrl) throw new Error("SEPOLIA_RPC_URL not set in .env");

  // Turn private key string into an Account
  const account = privateKeyToAccount(privateKey as `0x${string}`);

  // Create wallet client
  const client = createWalletClient({
    chain: sepolia,
    transport: http(rpcUrl),
    account,
  });

  console.log("🚀 Deploying with account:", account.address);

  // Deploy Transfer.sol
  const transferArtifact = await hre.artifacts.readArtifact("Transfer");
  const transferTx = await client.deployContract({
    abi: transferArtifact.abi,
    bytecode: transferArtifact.bytecode,
    args: [],
  });

  // Get deployed contract address
  const transferAddress = getContractAddress({
    from: account.address,
    nonce: BigInt((await client.getTransactionCount({ address: account.address })) - 1),
  });

  console.log("✅ Transfer deployed at:", transferAddress);
  console.log("   Tx hash:", transferTx);

  // Deploy MockToken.sol
  const mockTokenArtifact = await hre.artifacts.readArtifact("MockToken");
  const initialSupply = BigInt(1_000_000 * 10 ** 18);

  const mockTokenTx = await client.deployContract({
    abi: mockTokenArtifact.abi,
    bytecode: mockTokenArtifact.bytecode,
    args: ["Mock USD", "MUSD", initialSupply],
  });

  const mockTokenAddress = getContractAddress({
    from: account.address,
    nonce: BigInt((await client.getTransactionCount({ address: account.address })) - 1),
  });

  console.log("✅ MockToken deployed at:", mockTokenAddress);
  console.log("   Tx hash:", mockTokenTx);
}

main().catch((err) => {
  console.error(err);
  process.exitCode = 1;
});
