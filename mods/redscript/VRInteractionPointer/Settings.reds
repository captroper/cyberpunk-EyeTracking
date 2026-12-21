public class VRInteractionPointerSettings extends IScriptable {
  @runtimeProperty("ModSettings.mod", "VR Interaction Pointer")
  @runtimeProperty("ModSettings.displayName", "Targeting mode (0 Off, 1 Scanner, 2 Scanner + interaction prototype)")
  @runtimeProperty("ModSettings.min", "0")
  @runtimeProperty("ModSettings.max", "2")
  @runtimeProperty("ModSettings.step", "1")
  public let mode: Int32 = 1;
  @runtimeProperty("ModSettings.mod", "VR Interaction Pointer")
  @runtimeProperty("ModSettings.displayName", "Controller (0 Left, 1 Right)")
  @runtimeProperty("ModSettings.min", "0")
  @runtimeProperty("ModSettings.max", "1")
  @runtimeProperty("ModSettings.step", "1")
  public let side: Int32 = 1;
  @runtimeProperty("ModSettings.mod", "VR Interaction Pointer")
  @runtimeProperty("ModSettings.displayName", "Moving reticle (controller)")
  public let visualEnabled: Bool = true;
  @runtimeProperty("ModSettings.mod", "VR Interaction Pointer")
  @runtimeProperty("ModSettings.displayName", "Reticle sensitivity")
  @runtimeProperty("ModSettings.min", "0.25")
  @runtimeProperty("ModSettings.max", "20")
  @runtimeProperty("ModSettings.step", "0.25")
  public let gain: Float = 6.0;
  @runtimeProperty("ModSettings.mod", "VR Interaction Pointer")
  @runtimeProperty("ModSettings.displayName", "Vertical sensitivity")
  @runtimeProperty("ModSettings.min", "0.25")
  @runtimeProperty("ModSettings.max", "5")
  @runtimeProperty("ModSettings.step", "0.25")
  public let gainY: Float = 1.0;
  @runtimeProperty("ModSettings.mod", "VR Interaction Pointer")
  @runtimeProperty("ModSettings.displayName", "Horizontal offset")
  @runtimeProperty("ModSettings.min", "-1000")
  @runtimeProperty("ModSettings.max", "1000")
  @runtimeProperty("ModSettings.step", "25")
  public let biasX: Float = 0.0;
  @runtimeProperty("ModSettings.mod", "VR Interaction Pointer")
  @runtimeProperty("ModSettings.displayName", "Vertical offset")
  @runtimeProperty("ModSettings.min", "-1000")
  @runtimeProperty("ModSettings.max", "1000")
  @runtimeProperty("ModSettings.step", "25")
  public let biasY: Float = 0.0;
  @runtimeProperty("ModSettings.mod", "VR Interaction Pointer")
  @runtimeProperty("ModSettings.displayName", "Reticle travel range (1 = original)")
  @runtimeProperty("ModSettings.min", "1")
  @runtimeProperty("ModSettings.max", "4")
  @runtimeProperty("ModSettings.step", "0.25")
  public let travelRange: Float = 1.5;
  @runtimeProperty("ModSettings.mod", "VR Interaction Pointer")
  @runtimeProperty("ModSettings.displayName", "Wrist rotation only (ignore hand translation)")
  public let wristOnly: Bool = true;
  @runtimeProperty("ModSettings.mod", "VR Interaction Pointer")
  @runtimeProperty("ModSettings.displayName", "Eye tracking for scanner and interaction")
  public let eyeTracking: Bool = false;
  @runtimeProperty("ModSettings.mod", "VR Interaction Pointer")
  @runtimeProperty("ModSettings.displayName", "Show gaze reticle (smoothed visuals only)")
  public let showGazeReticle: Bool = false;
  @runtimeProperty("ModSettings.mod", "VR Interaction Pointer")
  @runtimeProperty("ModSettings.displayName", "Anchor scanner panels while reading (gaze, hidden reticle)")
  public let anchorScanner: Bool = true;
  @runtimeProperty("ModSettings.mod", "VR Interaction Pointer")
  @runtimeProperty("ModSettings.displayName", "Gaze retention angle (degrees, 0 Off)")
  @runtimeProperty("ModSettings.min", "0")
  @runtimeProperty("ModSettings.max", "35")
  @runtimeProperty("ModSettings.step", "1")
  public let retentionDegrees: Float = 18.0;
  @runtimeProperty("ModSettings.mod", "VR Interaction Pointer")
  @runtimeProperty("ModSettings.displayName", "Right bumper: manual scanner target lock (Steam Frame)")
  public let manualLock: Bool = true;
}
