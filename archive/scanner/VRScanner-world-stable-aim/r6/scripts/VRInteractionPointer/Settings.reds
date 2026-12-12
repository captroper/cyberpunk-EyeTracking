public class VRInteractionPointerSettings extends IScriptable {
  @runtimeProperty("ModSettings.mod", "VR Interaction Pointer")
  @runtimeProperty("ModSettings.displayName", "Targeting mode (0 Off, 1 Scanner, 2 All)")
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
  @runtimeProperty("ModSettings.displayName", "Moving reticle")
  public let visualEnabled: Bool = true;
  @runtimeProperty("ModSettings.mod", "VR Interaction Pointer")
  @runtimeProperty("ModSettings.displayName", "Reticle gain")
  @runtimeProperty("ModSettings.min", "0.25")
  @runtimeProperty("ModSettings.max", "20")
  @runtimeProperty("ModSettings.step", "0.25")
  public let gain: Float = 6.0;
  @runtimeProperty("ModSettings.mod", "VR Interaction Pointer")
  @runtimeProperty("ModSettings.displayName", "Vertical gain")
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
  @runtimeProperty("ModSettings.displayName", "Direction-only projection")
  public let directionOnly: Bool = false;
  @runtimeProperty("ModSettings.mod", "VR Interaction Pointer")
  @runtimeProperty("ModSettings.displayName", "Use parent widget dimensions")
  public let useOriginalScale: Bool = false;
  @runtimeProperty("ModSettings.mod", "VR Interaction Pointer")
  @runtimeProperty("ModSettings.displayName", "Diagnostic logging")
  public let diagnostics: Bool = true;
  @runtimeProperty("ModSettings.mod", "VR Interaction Pointer")
  @runtimeProperty("ModSettings.displayName", "Target from reticle (experimental)")
  public let reticleTargeting: Bool = true;
  @runtimeProperty("ModSettings.mod", "VR Interaction Pointer")
  @runtimeProperty("ModSettings.displayName", "Reticle projection calibration")
  @runtimeProperty("ModSettings.min", "0.25")
  @runtimeProperty("ModSettings.max", "20")
  @runtimeProperty("ModSettings.step", "0.25")
  public let projectionCalibration: Float = 9.0;
  @runtimeProperty("ModSettings.mod", "VR Interaction Pointer")
  @runtimeProperty("ModSettings.displayName", "Move scan arrows and progress (experimental)")
  public let moveScanIndicators: Bool = true;
  @runtimeProperty("ModSettings.mod", "VR Interaction Pointer")
  @runtimeProperty("ModSettings.displayName", "Reticle travel range (1 = original)")
  @runtimeProperty("ModSettings.min", "1")
  @runtimeProperty("ModSettings.max", "4")
  @runtimeProperty("ModSettings.step", "0.25")
  public let travelRange: Float = 1.5;
  @runtimeProperty("ModSettings.mod", "VR Interaction Pointer")
  @runtimeProperty("ModSettings.displayName", "Refresh scanner aim immediately (experimental)")
  public let refreshScanAim: Bool = true;
  @runtimeProperty("ModSettings.mod", "VR Interaction Pointer")
  @runtimeProperty("ModSettings.displayName", "Linear angular reticle movement")
  public let angularProjection: Bool = true;
  @runtimeProperty("ModSettings.mod", "VR Interaction Pointer")
  @runtimeProperty("ModSettings.displayName", "Wrist rotation only (ignore hand translation)")
  public let wristOnly: Bool = true;
  @runtimeProperty("ModSettings.mod", "VR Interaction Pointer")
  @runtimeProperty("ModSettings.displayName", "Use legacy reach override (diagnostic)")
  public let legacyReach: Bool = true;
  @runtimeProperty("ModSettings.mod", "VR Interaction Pointer")
  @runtimeProperty("ModSettings.displayName", "Scanner angle test (0 Off, 1 Scanner, 2 Aim, 3 Both)")
  @runtimeProperty("ModSettings.min", "0")
  @runtimeProperty("ModSettings.max", "3")
  @runtimeProperty("ModSettings.step", "1")
  public let angularTestMode: Int32 = 0;
  @runtimeProperty("ModSettings.mod", "VR Interaction Pointer")
  @runtimeProperty("ModSettings.displayName", "Override cached scanner camera orientation (test)")
  public let scannerPose: Bool = false;
  @runtimeProperty("ModSettings.mod", "VR Interaction Pointer")
  @runtimeProperty("ModSettings.displayName", "Lock scanner ray after selection (diagnostic)")
  public let fixedScannerTest: Bool = false;
  @runtimeProperty("ModSettings.mod", "VR Interaction Pointer")
  @runtimeProperty("ModSettings.displayName", "World-stable scanner targeting (test)")
  public let worldStableAim: Bool = true;
}
