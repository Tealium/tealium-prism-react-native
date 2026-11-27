import { useEffect, useState } from "react";
import {
  Text,
  TouchableOpacity,
  View,
  ScrollView,
  StyleSheet,
} from "react-native";
import { type EngineResponse } from "@tealium/prism-react-native-contextapi";
import { useTealium } from "../TealiumProvider";
import { useActiveInstanceGuard } from "../hooks/useActiveInstanceGuard";
import PlainTextInput from "../components/PlainTextInput";
import JsonPayload from "../components/JsonPayload";

// Context API demo: fetches the visitor's AudienceStream data from a Context
// API engine through `contextApi`, which TealiumProvider adds to every
// instance with `extend`. The native module runs because mobile_settings.json
// configures "ContextAPI" with a "context_api_region".
export default function ContextApiScreen() {
  const { activeInstance } = useTealium();
  const [engineId, setEngineId] = useState("");
  const [response, setResponse] = useState<EngineResponse | null>(null);
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const guard = useActiveInstanceGuard(activeInstance);

  // Drop any stale response when the active instance changes or goes away.
  useEffect(() => {
    setResponse(null);
    setLoading(false);
    setError(null);
  }, [activeInstance?.instanceId]);

  const handleFetch = () => {
    setError(null);
    setResponse(null);
    if (!activeInstance) {
      setError("No active instance. Create one on the Instances screen.");
      return;
    }
    const trimmedEngineId = engineId.trim();
    if (!trimmedEngineId) {
      setError("Enter an engine ID.");
      return;
    }
    setLoading(true);
    activeInstance.contextApi
      .fetchEngineResponse(trimmedEngineId)
      .then(guard((engineResponse) => setResponse(engineResponse)))
      .catch(guard((e) => setError(String(e))))
      .finally(guard(() => setLoading(false)));
  };

  return (
    <ScrollView style={styles.container} contentContainerStyle={styles.content}>
      <Text style={styles.sectionTitle}>Instance</Text>
      {activeInstance ? (
        <Text style={styles.instanceKey}>{activeInstance.instanceId}</Text>
      ) : (
        <Text style={styles.hint}>
          No active instance. Create one on the Instances screen.
        </Text>
      )}

      {activeInstance && (
        <>
          <Text style={styles.sectionTitle}>Context API</Text>
          <Text style={styles.hint}>
            Fetches the current visitor's audiences, badges, and attributes from
            a Context API engine. Configured in mobile_settings.json with
            "context_api_region": "us-east-1". The engine must belong to the
            instance's account and profile.
          </Text>
          <PlainTextInput
            style={styles.input}
            placeholder="Engine ID"
            value={engineId}
            onChangeText={setEngineId}
          />
          <TouchableOpacity
            style={[styles.button, loading && styles.buttonDisabled]}
            onPress={handleFetch}
            disabled={loading}
          >
            <Text style={styles.buttonText}>
              {loading ? "Fetching…" : "Fetch Engine Response"}
            </Text>
          </TouchableOpacity>
        </>
      )}

      {response && (
        <View style={styles.resultBox}>
          <Text style={styles.resultTitle}>Engine response</Text>
          <JsonPayload value={response} boxed={false} />
        </View>
      )}

      {error && (
        <View style={styles.error}>
          <Text style={styles.errorText}>{error}</Text>
        </View>
      )}
    </ScrollView>
  );
}

const styles = StyleSheet.create({
  container: {
    flex: 1,
    backgroundColor: "#fff",
  },
  content: {
    padding: 16,
    paddingBottom: 32,
  },
  sectionTitle: {
    fontSize: 18,
    fontWeight: "600",
    marginTop: 16,
    marginBottom: 12,
  },
  hint: {
    color: "#666",
    fontSize: 13,
    marginBottom: 12,
  },
  input: {
    borderWidth: 1,
    borderColor: "#ccc",
    borderRadius: 6,
    paddingHorizontal: 12,
    paddingVertical: 10,
    fontSize: 15,
    marginBottom: 8,
  },
  button: {
    backgroundColor: "#007AFF",
    paddingVertical: 12,
    paddingHorizontal: 22,
    borderRadius: 8,
    alignItems: "center",
    marginBottom: 8,
  },
  buttonDisabled: {
    opacity: 0.6,
  },
  buttonText: {
    color: "#fff",
    fontWeight: "600",
    fontSize: 15,
  },
  instanceKey: {
    fontSize: 14,
    fontFamily: "monospace",
    marginBottom: 8,
  },
  resultBox: {
    backgroundColor: "#f5f5f5",
    padding: 12,
    borderRadius: 6,
    marginTop: 12,
  },
  resultTitle: {
    fontSize: 14,
    fontWeight: "600",
    marginBottom: 6,
  },
  error: {
    backgroundColor: "#ffebee",
    padding: 12,
    borderRadius: 6,
    marginTop: 12,
  },
  errorText: {
    color: "#c62828",
    fontSize: 14,
  },
});
