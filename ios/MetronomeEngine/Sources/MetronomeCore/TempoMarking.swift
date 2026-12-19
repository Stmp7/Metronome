/// Traditional tempo names, shown beside the BPM so the number means something to beginners.
public enum TempoMarking: String, CaseIterable, Sendable {
    case grave = "Grave"
    case largo = "Largo"
    case adagio = "Adagio"
    case andante = "Andante"
    case moderato = "Moderato"
    case allegro = "Allegro"
    case vivace = "Vivace"
    case presto = "Presto"
    case prestissimo = "Prestissimo"

    public init(bpm: Double) {
        switch bpm {
        case ..<40: self = .grave
        case ..<60: self = .largo
        case ..<76: self = .adagio
        case ..<108: self = .andante
        case ..<120: self = .moderato
        case ..<156: self = .allegro
        case ..<176: self = .vivace
        case ..<200: self = .presto
        default: self = .prestissimo
        }
    }
}
