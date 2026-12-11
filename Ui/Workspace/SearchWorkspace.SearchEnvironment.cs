using RolltheSpire2.Search.Contracts;

namespace RolltheSpire2.Ui.Workspace;

internal sealed partial class SearchWorkspace
{
    internal bool OrdinarySearchAvailable { get; private set; } = true;

    internal SeedSearchEnvironment SearchEnvironment =>
        !OrdinarySearchAvailable || _preferences.SeedSearchEnvironment == nameof(SeedSearchEnvironment.Compatible)
            ? SeedSearchEnvironment.Compatible : SeedSearchEnvironment.Ordinary;

    internal bool HasChosenSearchEnvironment => !OrdinarySearchAvailable || _preferences.SeedSearchEnvironment is
        nameof(SeedSearchEnvironment.Ordinary) or nameof(SeedSearchEnvironment.Compatible);

    internal event Action<SeedSearchEnvironment, SeedSearchEnvironment>? SearchEnvironmentChanging;
    internal event Action<SeedSearchEnvironment>? SearchEnvironmentChanged;

    internal void SetSearchEnvironment(SeedSearchEnvironment environment)
    {
        if (environment is not (SeedSearchEnvironment.Ordinary or SeedSearchEnvironment.Compatible))
            throw new ArgumentOutOfRangeException(nameof(environment));
        if (!OrdinarySearchAvailable) return;
        var previous = SearchEnvironment;
        if ((previous == environment && HasChosenSearchEnvironment) || Runtime.Receiving) return;

        if (previous != environment) SearchEnvironmentChanging?.Invoke(previous, environment);
        _preferences.SeedSearchEnvironment = environment.ToString();
        MarkPreferencesDirty();
        FlushPreferences();
        SearchEnvironmentChanged?.Invoke(environment);
    }
}
