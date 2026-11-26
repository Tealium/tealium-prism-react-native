import { TurboModuleRegistry, type TurboModule } from "react-native";

export interface Spec extends TurboModule {
  /**
   * Fetches the engine response of `engineId` for the instance `instanceId`
   * and resolves it as a JSON-encoded object. The native bridge omits every
   * field the SDK's `EngineResponse` leaves absent, so both platforms produce
   * the same JSON.
   */
  fetchEngineResponse(instanceId: string, engineId: string): Promise<string>;
}

export default TurboModuleRegistry.get<Spec>("TealiumPrismContextApi");
