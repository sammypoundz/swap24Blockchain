import "./App.css";
import { useAccount, useConnect, useDisconnect, useSendTransaction } from "wagmi";
import { parseEther } from "viem";
import { useState } from "react";

function App() {
  const { address, isConnected } = useAccount();
  const { connect, connectors, status, error } = useConnect();
  const { disconnect } = useDisconnect();

  // State for transfer
  const [to, setTo] = useState("");
  const [amount, setAmount] = useState("");

  const { sendTransaction, isPending } = useSendTransaction();

  return (
    <div style={{ padding: "2rem", fontFamily: "Arial, sans-serif" }}>
      <h1>Swap24 Prototype</h1>
      <p>Welcome! Let’s connect your wallet and place a trade.</p>

      {!isConnected ? (
        <>
          {connectors.map((connector) => (
            <button
              key={connector.id}
              onClick={() => connect({ connector })}
              disabled={status === "pending"}
              style={{
                padding: "0.7rem 1.2rem",
                background: "#4cafef",
                color: "#fff",
                border: "none",
                borderRadius: "8px",
                cursor: "pointer",
                marginTop: "1rem",
                display: "block",
              }}
            >
              {status === "pending"
                ? `Connecting to ${connector.name}...`
                : `Connect with ${connector.name}`}
            </button>
          ))}
          {error && <p style={{ color: "red" }}>Error: {error.message}</p>}
        </>
      ) : (
        <div style={{ marginTop: "1rem" }}>
          <p>✅ Connected: <b>{address}</b></p>

          <button
            onClick={() => disconnect()}
            style={{
              padding: "0.7rem 1.2rem",
              background: "#f44336",
              color: "#fff",
              border: "none",
              borderRadius: "8px",
              cursor: "pointer",
              marginBottom: "1.5rem",
            }}
          >
            Disconnect
          </button>

          {/* ETH Transfer Form */}
          <div style={{ maxWidth: "400px" }}>
            <h3>Send ETH</h3>
            <input
              type="text"
              placeholder="Recipient address (0x...)"
              value={to}
              onChange={(e) => setTo(e.target.value)}
              style={{ width: "100%", padding: "0.6rem", marginBottom: "0.8rem" }}
            />
            <input
              type="number"
              placeholder="Amount in ETH"
              value={amount}
              onChange={(e) => setAmount(e.target.value)}
              style={{ width: "100%", padding: "0.6rem", marginBottom: "0.8rem" }}
            />
            <button
              onClick={() =>
                sendTransaction({
                  to: to as `0x${string}`,   // 🔥 fixed type error
                  value: parseEther(amount),
                })
              }
              disabled={isPending || !to || !amount}
              style={{
                padding: "0.7rem 1.2rem",
                background: "#4caf50",
                color: "#fff",
                border: "none",
                borderRadius: "8px",
                cursor: "pointer",
              }}
            >
              {isPending ? "Sending..." : "Send ETH"}
            </button>

          </div>
        </div>
      )}
    </div>
  );
}

export default App;
