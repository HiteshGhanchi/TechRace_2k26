import { useState } from "react";
import logo from './assets/logo2.png'
import artboard from './assets/artboard.png'

interface Props {
  onLoginSuccess: () => void;
}

export default function LoginPage({ onLoginSuccess }: Props) {
  const [username, setUsername] = useState("");
  const [password, setPassword] = useState("");
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState("");

  const handleLogin = async () => {
		setLoading(true);
		setError("");

		try {
			const response = await fetch(`${import.meta.env.VITE_BACKEND_URL as string}/api/admin/login/das`, {
				method: "POST",
				headers: {
					"Content-Type": "application/json",
				},
				body: JSON.stringify({
					cid: username,
					password: password,
				}),
			});

			const data = await response.json();

			if (data.status === "1") {
				// Save token
				localStorage.setItem("admin_token", data.token);
				localStorage.setItem("admin_role", data.role);

				onLoginSuccess();
			} else {
				setError(data.message || "Login failed");
			}

		} catch (err) {
			setError("Server unreachable");
		}

		setLoading(false);
		};


  return (
    <div className="h-screen flex items-center justify-center bg-gradient-to-b from-[#0A1425] to-[#0F1C2E]">
      <div className="absolute bottom-4 right-4 flex items-center">
        {/* <span className="pt-1">For <i>OCULUS, SPIT</i></span> */}
        <img src={artboard} alt="oculus_logo" className="w-16 pl-3"/>
      </div>
      
      <div className="w-96 login-card">

        {logo == null ? (
          <h1 className="text-4xl text-center">
          TECHRACE
          </h1>
          ) : (
            <div className="w-[300px] h-[75px]">
              <div className="mb-2 moving-gradient-png"/>
            </div>
          )
        }

        <h2 className="text-sm font-normal italic text-center mb-5">
          Monitoring Dashboard
        </h2>

        <div className="space-y-5">

          <input
            value={username}
            onChange={(e) => setUsername(e.target.value)}
            placeholder="Username"
            className="w-full bg-white/5 border border-cyan-500/20 rounded-md px-4 py-2 text-sm text-white focus:outline-none focus:border-cyan-400 focus:shadow-[0_0_8px_rgba(0,224,255,0.4)]"
          />

          <input
            type="password"
            value={password}
            onChange={(e) => setPassword(e.target.value)}
            placeholder="Password"
            className="w-full bg-white/5 border border-cyan-500/20 rounded-md px-4 py-2 text-sm text-white focus:outline-none focus:border-cyan-400 focus:shadow-[0_0_8px_rgba(0,224,255,0.4)]"
          />

          {error && (
            <div className="text-red-400 text-xs">{error}</div>
          )}

          <button
            onClick={handleLogin}
            disabled={loading}
            className="w-full bg-cyan-500/20 border border-cyan-400/40 text-cyan-300 py-2 rounded-md hover:shadow-[0_0_12px_rgba(0,224,255,0.4)] transition-all"
          >
            {loading ? "Authenticating..." : "Login"}
          </button>

        </div>
      </div>
    </div>
  );
}
