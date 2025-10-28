import hre from "hardhat";

const transferContract = "<TRANSFER_CONTRACT_ADDRESS>";
const tokenAddress = "<MOCKTOKEN_ADDRESS>";

async function main() {
  const [signer] = await hre.ethers.getSigners();
  const token = await hre.ethers.getContractAt("MockToken", tokenAddress, signer);

  const tx = await token.approve(transferContract, hre.ethers.parseEther("100"));
  await tx.wait();

  console.log("✅ Approved 100 MUSD to Transfer contract");
}

main().catch((err) => {
  console.error(err);
  process.exitCode = 1;
});
