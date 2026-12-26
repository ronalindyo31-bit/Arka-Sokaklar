
using UnityEngine;

public class CameraController : MonoBehaviour
{
    [Header("Target")]
    public Transform target;

    [Header("Camera Settings")]
    public float distance = 5f;
    public float height = 2f;
    public float sensitivity = 0.15f;

    [Header("Rotation")]
    public float minPitch = -20f;
    public float maxPitch = 65f;

    private float yaw;
    private float pitch = 15f;
    private Vector2 lookInput;

    private void Start()
    {
        if (target == null)
        {
            Debug.LogError("Camera target atanmadi!");
            enabled = false;
            return;
        }

        yaw = target.eulerAngles.y;
    }

    // Mobil ekran sürükleme sistemi bu fonksiyonu kullanacak.
    public void SetLookInput(Vector2 input)
    {
        lookInput = input;
    }

    private void LateUpdate()
    {
        yaw += lookInput.x * sensitivity;
        pitch -= lookInput.y * sensitivity;

        pitch = Mathf.Clamp(pitch, minPitch, maxPitch);
        lookInput = Vector2.zero;

        Quaternion rotation = Quaternion.Euler(pitch, yaw, 0f);

        Vector3 focusPoint = target.position + Vector3.up * height;
        Vector3 cameraPosition =
            focusPoint - rotation * Vector3.forward * distance;

        transform.position = cameraPosition;
        transform.rotation = rotation;
    }
}
