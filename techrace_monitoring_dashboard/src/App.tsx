import { useEffect, useState } from "react";
import LoginPage from "./LoginPage";
import LoadingScreen from "./LoadingScreen";
import AdminDashboard from "./AdminDashboard";

type Stage = "checking" | "login" | "loading" | "dashboard";

function App() {
  const [stage, setStage] = useState<Stage>("checking");

  useEffect(() => {
    const token = localStorage.getItem("admin_token");

    if (token) {
      setStage("dashboard");
    } else {
      setStage("login");
    }
  }, []);

  if (stage === "checking") return null;

  if (stage === "login")
    return <LoginPage onLoginSuccess={() => setStage("loading")} />;

  if (stage === "loading")
    return <LoadingScreen onComplete={() => setStage("dashboard")} />;

  return <AdminDashboard />;
}

export default App;
