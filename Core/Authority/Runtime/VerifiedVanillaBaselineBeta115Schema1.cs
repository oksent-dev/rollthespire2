namespace RolltheSpire2.Core.Authority.Runtime;

internal static class VerifiedVanillaBaselineBeta115Schema1
{
    internal static readonly VerifiedVanillaBaseline Value = FromCapture();

    private static VerifiedVanillaBaseline FromCapture()
    {
        // The native 0.115.0 capture changes the Cards domain and retains the
        // full unlock universe and the other semantic domains from 0.114.0.
        var previous = VerifiedVanillaBaselineBeta114Schema1.Value;
        return previous with
        {
            GameVersion = "0.115.0",
            DomainHashes = new Dictionary<string, string>(previous.DomainHashes, StringComparer.Ordinal)
            {
                [RuntimeAuthorityDomains.Cards] = "e346baaba4a40cb73a330964b32602a5c73271316bf058d4c0d33f2833ae9c46"
            },
            OverallSemanticHash = "1e06b71df17c6808e7856a93248e27bab152efc1244ab1de918fc9947a0ec321",
            VerificationEvidence = "Vanilla115Schema1:5b7e59a8:2026-12-11:candidate-sha256=7ee60fc49c03b30af3a80a4f7b202ed746ecda3416476f1df9413c9cc5ac2c98"
        };
    }
}
