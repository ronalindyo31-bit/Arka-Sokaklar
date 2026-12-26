
using UnityEngine;
using UnityEngine.EventSystems;

public class MobileJoystick : MonoBehaviour,
    IPointerDownHandler,
    IDragHandler,
    IPointerUpHandler
{
    [Header("Joystick")]
    public RectTransform background;
    public RectTransform handle;

    [Header("Player")]
    public PlayerController player;

    public float handleLimit = 60f;

    private Vector2 input;

    public void OnPointerDown(PointerEventData eventData)
    {
        OnDrag(eventData);
    }

    public void OnDrag(PointerEventData eventData)
    {
        if (background == null || handle == null)
            return;

        RectTransformUtility.ScreenPointToLocalPointInRectangle(
            background,
            eventData.position,
            eventData.pressEventCamera,
            out Vector2 position
        );

        input = Vector2.ClampMagnitude(
            position / handleLimit, 1f
        );

        handle.anchoredPosition = input * handleLimit;

        if (player != null)
            player.SetMoveInput(input);
    }

    public void OnPointerUp(PointerEventData eventData)
    {
        input = Vector2.zero;

        if (handle != null)
            handle.anchoredPosition = Vector2.zero;

        if (player != null)
            player.SetMoveInput(Vector2.zero);
    }
}
