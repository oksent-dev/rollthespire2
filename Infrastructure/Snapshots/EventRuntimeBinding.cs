using HarmonyLib;
using MegaCrit.Sts2.Core.Models;
using MegaCrit.Sts2.Core.Multiplayer.Game;

namespace RolltheSpire2.Infrastructure.Snapshots;

internal static class EventRuntimeBinding
{
    // 0.115 exposes the same ordered events as IEnumerable instead of a list.
    // Bind once so one mod binary works with both CLR getter signatures.
    private static readonly Func<EventSynchronizer, IEnumerable<EventModel>> ReadEvents =
        AccessTools.DeclaredPropertyGetter(typeof(EventSynchronizer), "Events")
            .CreateDelegate<Func<EventSynchronizer, IEnumerable<EventModel>>>();

    internal static EventModel? AtSlot(EventSynchronizer synchronizer, int slot) =>
        ReadEvents(synchronizer).ElementAtOrDefault(slot);

    internal static EventModel? OnlyEvent(EventSynchronizer synchronizer)
    {
        using var events = ReadEvents(synchronizer).GetEnumerator();
        if (!events.MoveNext()) return null;
        var first = events.Current;
        return events.MoveNext() ? null : first;
    }
}
