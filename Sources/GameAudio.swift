import AVFoundation

// The game never sets the output volume. iOS controls the media route and
// hardware volume, and the speaker button remains an independent master mute.
final class Audio {
    static let shared = Audio()
    let college = CollegeAudio()
    private var active = true
    var enabled = !UserDefaults.standard.bool(forKey:"muted") {
        didSet {
            UserDefaults.standard.set(!enabled,forKey:"muted")
            college.setAudible(enabled && active)
        }
    }
    private init() {
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.playback,mode:.default,options:[.mixWithOthers])
        } catch { GameDiagnostics.shared.failure("audio.category",error) }
        college.setAudible(enabled)
    }
    func setActive(_ on: Bool) {
        active = on
        college.setAudible(on && enabled)
    }
    func stadium(_ on: Bool) {
        if !on { silencePulse() }
        college.setField(on)
    }
    func cue(_ key: String,_ volume: Float = 0.5) {
        guard active && enabled else { return }
        if key == "click" { college.click(); return }
        guard college.live else { return }
        switch key {
        case "audible": college.adjust()
        case "lunge": college.effect("effort",0.19)
        case "audience_dis": college.effect("field.groan",0.17)
        case "audience_fg": college.effect("roar",0.7)
        case "timeout": college.effect("whistle",0.13)
        default: college.effect(key,volume*0.75)
        }
    }
    func impact(big: Bool = false) {
        guard college.live else { return }
        college.effect(big ? "bigHit":"hit",big ? 0.33:0.38)
        college.effect("exert",0.21)
        if big { college.effect("fall",0.2) }
    }
    private var bed = -1.0, drive = -1.0
    func silencePulse() {
        college.endPressure()
        bed = -1; drive = -1
    }
    func crowd(_ pulse: StadiumPulse) {
        guard college.live else { return }
        if bed != pulse.bed { bed = pulse.bed; college.ambience(bed) }
        if pulse.cheer > 0 { college.effect("reaction",Float(pulse.cheer)*0.62) }
        let v = pulse.drive
        if abs(v-drive) > 0.015 || (drive > 0 && v == 0) {
            drive = v
            college.pressure(v)
            if v == 0 {
                DispatchQueue.main.asyncAfter(deadline:.now()+0.45) { [weak self] in
                    if self?.drive == 0 { self?.college.endPressure() }
                }
            }
        }
    }
}
