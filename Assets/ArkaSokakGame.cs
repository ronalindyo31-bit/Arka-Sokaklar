using System.Collections.Generic;
using UnityEngine;

// Sahne kurmaya gerek yok: Play'e basınca her şey kendiliğinden oluşur.
public class ArkaSokakGame : MonoBehaviour
{
    [RuntimeInitializeOnLoadMethod(RuntimeInitializeLoadType.AfterSceneLoad)]
    static void Boot() { new GameObject("ArkaSokak").AddComponent<ArkaSokakGame>(); }

    enum Page { Menu, Game, Garage, Settings, Talk }
    Page page = Page.Menu;

    class Bike { public string name; public int price; public float speed; public string model; public Color color; public Transform t; }
    readonly Bike[] bikes = {
        new Bike{name="Mahalle 125", price=0,     speed=14, model="bike_cg125",       color=new Color(.75f,.1f,.1f)},
        new Bike{name="Gece 250",    price=8000,  speed=19, model="bike_naked_black", color=new Color(.1f,.1f,.12f)},
        new Bike{name="Duman 400",   price=20000, speed=25, model="bike_naked_grey",  color=Color.gray}};

    Transform player, rider, cam;
    Bike riding;
    int money, day, selected, job, owned;
    float clock, food, water, speed, msgTime;
    bool snow = true, sound = true, farCam;
    string msg = "";
    Vector2 stick;
    Vector3 stickStart;
    int stickFinger = -99;
    readonly List<Vector2> held = new List<Vector2>(), taps = new List<Vector2>();
    readonly List<Transform> flakes = new List<Transform>();
    readonly List<Vector3> walls = new List<Vector3>();
    readonly Vector3 talker = new Vector3(7, 0, 9);
    readonly string[] places = { "Bakkal", "Çay Ocağı", "Berber", "Tamirci" };
    readonly Vector3[] spots = { new Vector3(-24,0,15), new Vector3(24,0,15), new Vector3(-24,0,-15), new Vector3(24,0,-15) };
    Transform marker;
    AudioSource audioSource;
    AudioClip horn;
    GUIStyle style;

    void Start()
    {
        Screen.orientation = ScreenOrientation.LandscapeLeft;
        Application.targetFrameRate = 60;
        foreach (var c in FindObjectsOfType<Camera>()) c.gameObject.SetActive(false);
        var camera = new GameObject("Kamera").AddComponent<Camera>();
        camera.gameObject.AddComponent<AudioListener>();
        camera.clearFlags = CameraClearFlags.SolidColor;
        camera.backgroundColor = new Color(.62f,.68f,.76f);
        cam = camera.transform;
        RenderSettings.fog = true;
        RenderSettings.fogColor = camera.backgroundColor;
        RenderSettings.fogMode = FogMode.Linear;
        RenderSettings.fogStartDistance = 30; RenderSettings.fogEndDistance = 100;
        if (FindObjectOfType<Light>() == null) {
            var l = new GameObject("Güneş").AddComponent<Light>();
            l.type = LightType.Directional; l.transform.rotation = Quaternion.Euler(50,-30,0);
        }
        BuildCity();

        player = new GameObject("Oyuncu").transform;
        rider = Model("rider", new Color(.1f,.1f,.15f), new Vector3(.5f,.8f,.3f));
        Stand(rider); SetRider(player);
        for (int i = 0; i < bikes.Length; i++) {
            bikes[i].t = new GameObject(bikes[i].name).transform;
            var m = Model(bikes[i].model, bikes[i].color, new Vector3(.4f,.8f,1.8f));
            m.SetParent(bikes[i].t, false);
            m.localRotation = Quaternion.Euler(0,180,0);
            m.localPosition = Vector3.up * .31f;
            bikes[i].t.position = new Vector3(-3 + i*2.5f, 0, 6);
        }
        var npc = Model("rider", new Color(.1f,.4f,.2f), new Vector3(.5f,.8f,.3f));
        Stand(npc); npc.position = talker + Vector3.up*.75f;
        marker = Box(Vector3.zero, new Vector3(1,.1f,1)*2.5f, Color.yellow).transform;

        audioSource = gameObject.AddComponent<AudioSource>();
        var data = new float[22050];
        for (int i = 0; i < data.Length; i++) data[i] = .2f * (Mathf.Sign(Mathf.Sin(i*.11f)) + Mathf.Sign(Mathf.Sin(i*.14f)));
        horn = AudioClip.Create("korna", data.Length, 1, 44100, false); horn.SetData(data, 0);
        Load();
    }

    GameObject Box(Vector3 p, Vector3 s, Color c)
    {
        var g = GameObject.CreatePrimitive(PrimitiveType.Cube);
        Destroy(g.GetComponent<Collider>());
        g.transform.position = p; g.transform.localScale = s;
        g.GetComponent<Renderer>().material.color = c;
        return g;
    }

    // .glb Assets/Resources içindeyse onu kullanır, yoksa kutu koyar.
    Transform Model(string file, Color c, Vector3 size)
    {
        var prefab = Resources.Load<GameObject>(file);
        if (prefab != null) return Instantiate(prefab).transform;
        var root = new GameObject(file).transform;
        Box(Vector3.zero, size, c).transform.SetParent(root, false);
        return root;
    }

    static Transform Find(Transform root, string n)
    {
        foreach (var t in root.GetComponentsInChildren<Transform>()) if (t.name == n) return t;
        return null;
    }

    static void Pose(Transform r, string n, float x)
    {
        var t = Find(r, n); if (t != null) t.localRotation = Quaternion.Euler(x,0,0);
    }

    static void Stand(Transform r)
    {
        foreach (var s in new[]{"L","R"}) { Pose(r,"thigh_"+s,-90); Pose(r,"shin_"+s,90); Pose(r,"forearm_"+s,-80); Pose(r,"upper_arm_"+s,0); }
    }

    void SetRider(Transform parent)
    {
        rider.SetParent(parent, false);
        rider.localRotation = Quaternion.Euler(0,180,0);
        rider.localPosition = Vector3.up * .75f;
    }

    void BuildCity()
    {
        Box(new Vector3(0,-.55f,0), new Vector3(140,1,140), new Color(.82f,.84f,.87f));
        Color[] cols = { new Color(.45f,.43f,.42f), new Color(.7f,.5f,.4f), new Color(.8f,.72f,.55f) };
        for (int x = -2; x <= 2; x++) for (int z = -2; z <= 2; z++) {
            if (x == 0 && z == 0) continue;
            var p = new Vector3(x*24, 0, z*24); float h = 4 + Mathf.Abs(x*3+z*2) % 5;
            Box(p + Vector3.up*h/2, new Vector3(12,h,12), cols[Mathf.Abs(x+z*2)%3]);
            Box(p + Vector3.up*(h+.2f), new Vector3(12.8f,.4f,12.8f), new Color(.9f,.92f,.95f));
            for (int i = -1; i <= 1; i++) for (int side = -1; side <= 1; side += 2)
                Box(p + new Vector3(i*3.5f,2.5f,side*6.02f), new Vector3(1.8f,1.4f,.05f), new Color(.15f,.2f,.28f));
            walls.Add(p);
        }
        for (int i = 0; i < 250; i++)
            flakes.Add(Box(new Vector3(Random.Range(-15f,15),Random.Range(0f,10),Random.Range(-15f,15)), Vector3.one*.05f, Color.white).transform);
    }

    void Load()
    {
        money = PlayerPrefs.GetInt("money",1000); day = PlayerPrefs.GetInt("day",1);
        selected = PlayerPrefs.GetInt("bike",0); owned = PlayerPrefs.GetInt("owned",1);
        job = PlayerPrefs.GetInt("job",0); clock = 540; food = water = 100;
    }

    void Save()
    {
        PlayerPrefs.SetInt("money",money); PlayerPrefs.SetInt("day",day); PlayerPrefs.SetInt("bike",selected);
        PlayerPrefs.SetInt("owned",owned); PlayerPrefs.SetInt("job",job); PlayerPrefs.Save();
    }

    void Say(string s) { msg = s; msgTime = 3; }

    // Ekran 1600x720 sanal tuvale ölçeklenir.
    Vector2 Virtual(Vector2 p) { return new Vector2(p.x*1600/Screen.width, (Screen.height-p.y)*720/Screen.height); }

    void ReadInput()
    {
        held.Clear();
        bool stickDown = false;
        int n = Input.touchCount > 0 ? Input.touchCount : (Input.GetMouseButton(0) || Input.GetMouseButtonUp(0) ? 1 : 0);
        for (int i = 0; i < n; i++) {
            bool touch = Input.touchCount > 0;
            int id = touch ? Input.GetTouch(i).fingerId : -1;
            Vector2 p = Virtual(touch ? Input.GetTouch(i).position : (Vector2)Input.mousePosition);
            bool began = touch ? Input.GetTouch(i).phase == TouchPhase.Began : Input.GetMouseButtonDown(0);
            bool ended = touch ? Input.GetTouch(i).phase >= TouchPhase.Ended : Input.GetMouseButtonUp(0);
            if (began) { taps.Add(p); if (page == Page.Game && p.x < 500 && p.y > 360) { stickFinger = id; stickStart = p; } }
            if (ended) continue;
            if (id == stickFinger) { stick = Vector2.ClampMagnitude((p - (Vector2)stickStart)/80, 1); stickDown = true; }
            else held.Add(p);
        }
        if (!stickDown) { stick = Vector2.zero; stickFinger = -99; }
    }

    static readonly Rect GasRect = new Rect(1380,540,180,140), BrakeRect = new Rect(1180,580,170,100);
    bool Holding(Rect r) { foreach (var p in held) if (r.Contains(p)) return true; return false; }

    void Update()
    {
        ReadInput();
        AudioListener.volume = sound ? 1 : 0;
        foreach (var f in flakes) {
            f.gameObject.SetActive(snow);
            f.position += Vector3.down * Time.deltaTime * 1.5f;
            if (f.position.y < 0) f.position = player.position + new Vector3(Random.Range(-15f,15),10,Random.Range(-15f,15));
        }
        marker.position = spots[job % 4] + Vector3.up*.05f;
        if (page == Page.Game) Play(Time.deltaTime);
        var back = page == Page.Game ? player.forward : new Vector3(.4f,0,1).normalized;
        float d = farCam ? 8 : 5;
        cam.position = Vector3.Lerp(cam.position, player.position - back*d + Vector3.up*(d*.55f), 6*Time.deltaTime);
        cam.LookAt(player.position + Vector3.up*1.2f);
    }

    void Play(float dt)
    {
        clock += dt; msgTime -= dt;
        if (clock >= 1440) { clock = 0; day++; Save(); }
        food = Mathf.Max(0, food - dt*.25f); water = Mathf.Max(0, water - dt*.35f);
        float x = stick.x + Input.GetAxisRaw("Horizontal"), y = -stick.y + Input.GetAxisRaw("Vertical");
        float target;
        if (riding != null) {
            bool gas = Holding(GasRect) || y > .3f, brake = Holding(BrakeRect) || y < -.3f;
            target = gas ? riding.speed : 0;
            speed = Mathf.MoveTowards(speed, target, dt*(brake ? 25 : gas ? 8 : 4));
            if (brake) speed = Mathf.MoveTowards(speed, 0, dt*25);
            player.Rotate(0, x*90*dt*Mathf.Clamp01(speed/4), 0);
        } else {
            speed = Mathf.Clamp(y,-.5f,1) * (food > 0 && water > 0 ? 4.5f : 2);
            player.Rotate(0, x*140*dt, 0);
        }
        var next = player.position + player.forward*speed*dt;
        bool hit = Mathf.Abs(next.x) > 66 || Mathf.Abs(next.z) > 66;
        foreach (var w in walls) if (Mathf.Abs(next.x-w.x) < 6.5f && Mathf.Abs(next.z-w.z) < 6.5f) hit = true;
        if (hit) speed = 0; else player.position = next;
        if (riding != null) {
            riding.t.SetPositionAndRotation(player.position, player.rotation * Quaternion.Euler(0,0,-x*speed));
        } else {
            float swing = Mathf.Sin(Time.time*9) * 30 * Mathf.Clamp01(Mathf.Abs(speed));
            Pose(rider,"thigh_L",-90+swing); Pose(rider,"thigh_R",-90-swing);
        }
        if (Vector3.Distance(player.position, spots[job%4]) < 3) {
            if (job%4 == 0) food = 100;
            if (job%4 == 1) water = 100;
            money += 250; Say(places[job%4] + " işi tamam, +250 TL"); job++; Save();
        }
    }

    void Act()
    {
        if (riding != null) {
            if (speed > 2) { Say("Önce yavaşla"); return; }
            SetRider(player); Stand(rider); player.position += player.right; riding = null; speed = 0; return;
        }
        if (Vector3.Distance(player.position, talker) < 3) { page = Page.Talk; return; }
        var b = bikes[selected];
        if (Vector3.Distance(player.position, b.t.position) > 3) { Say("Kendi motorunun yanına git: " + b.name); return; }
        riding = b; speed = 0;
        player.SetPositionAndRotation(b.t.position, b.t.rotation);
        SetRider(player); rider.localPosition = new Vector3(0,.98f,-.3f);
        foreach (var s in new[]{"L","R"}) { Pose(rider,"thigh_"+s,0); Pose(rider,"shin_"+s,0); Pose(rider,"upper_arm_"+s,40); Pose(rider,"forearm_"+s,-17); }
    }

    void Panel(Rect r, Color c) { GUI.color = c; GUI.DrawTexture(r, Texture2D.whiteTexture); GUI.color = Color.white; }

    void Text(Rect r, string s, int size, Color c, TextAnchor a = TextAnchor.MiddleCenter)
    {
        style.fontSize = size; style.alignment = a; style.normal.textColor = c; GUI.Label(r, s, style);
    }

    bool Button(Rect r, string s, bool main = false)
    {
        Panel(r, main ? new Color(.95f,.72f,.15f) : new Color(.07f,.09f,.12f,.85f));
        Text(r, s, 32, main ? Color.black : Color.white);
        for (int i = 0; i < taps.Count; i++) if (r.Contains(taps[i])) { taps.RemoveAt(i); return true; }
        return false;
    }

    void OnGUI()
    {
        if (Event.current.type != EventType.Repaint) return;
        if (style == null) style = new GUIStyle(GUI.skin.label) { fontStyle = FontStyle.Bold, wordWrap = true };
        GUI.matrix = Matrix4x4.Scale(new Vector3(Screen.width/1600f, Screen.height/720f, 1));
        var shown = page;
        if (shown == Page.Menu) Menu();
        else if (shown == Page.Game) Hud();
        else if (shown == Page.Garage) Garage();
        else if (shown == Page.Settings) Settings();
        else Talk();
        taps.Clear();
    }

    void Menu()
    {
        Text(new Rect(80,50,600,100), "ARKA SOKAK 3D", 70, Color.white);
        if (Button(new Rect(150,190,450,120), "DEVAM ET", true)) page = Page.Game;
        else if (Button(new Rect(150,330,450,80), "YENİ OYUN")) { PlayerPrefs.DeleteAll(); Load(); riding = null; SetRider(player); Stand(rider); player.position = Vector3.zero; page = Page.Game; }
        else if (Button(new Rect(150,430,450,80), "GARAJ")) page = Page.Garage;
        else if (Button(new Rect(150,530,450,80), "AYARLAR")) page = Page.Settings;
        Text(new Rect(1150,40,400,60), "Gün " + day + "   " + money + " TL", 34, Color.white);
    }

    void Back() { if (Button(new Rect(40,30,200,80), "GERİ")) { Save(); page = Page.Menu; } }

    void Garage()
    {
        Panel(new Rect(0,0,1600,720), new Color(.05f,.09f,.12f,.95f)); Back();
        Text(new Rect(1150,30,400,80), money + " TL", 40, Color.white);
        for (int i = 0; i < bikes.Length; i++) {
            var b = bikes[i]; float x = 100 + i*480; bool have = (owned & (1<<i)) != 0;
            Panel(new Rect(x,170,440,460), new Color(.15f,.15f,.17f));
            Panel(new Rect(x+90,220,260,130), b.color);
            Text(new Rect(x,370,440,60), b.name, 40, Color.white);
            Text(new Rect(x,430,440,50), "Hız " + (int)(b.speed*4.5f) + " km/sa", 28, Color.gray);
            string label = selected == i ? "KULLANIMDA" : have ? "SEÇ" : b.price + " TL";
            if (Button(new Rect(x+40,510,360,90), label, selected != i)) {
                if (riding != null) Say("Önce motordan in");
                else if (have) selected = i;
                else if (money >= b.price) { money -= b.price; owned |= 1<<i; selected = i; }
                else Say("Paran yetmiyor");
                msgTime = 3; Save();
            }
        }
        if (msgTime > 0) Text(new Rect(400,640,800,60), msg, 32, Color.yellow);
        msgTime -= Time.deltaTime;
    }

    void Settings()
    {
        Panel(new Rect(0,0,1600,720), new Color(.05f,.09f,.12f,.95f)); Back();
        if (Button(new Rect(550,200,500,90), "Ses: " + (sound ? "AÇIK" : "KAPALI"))) sound = !sound;
        if (Button(new Rect(550,320,500,90), "Kar: " + (snow ? "AÇIK" : "KAPALI"))) snow = !snow;
        if (Button(new Rect(550,440,500,90), "Kamera: " + (farCam ? "UZAK" : "YAKIN"))) farCam = !farCam;
    }

    void Talk()
    {
        Panel(new Rect(100,300,900,110), new Color(0,0,0,.75f));
        Text(new Rect(130,300,860,110), "Tesbihli Rıfat: Hayırdır yeğen, mahallede işler nasıl?", 32, Color.white);
        if (Button(new Rect(100,430,900,70), "İş var mı abi?")) { Say("Sarı işarete git: " + places[job%4]); page = Page.Game; }
        else if (Button(new Rect(100,515,900,70), "Bir çay ısmarla (50 TL)")) {
            if (money >= 50) { money -= 50; water = 100; Say("Çay içildi"); } else Say("Cepte para yok");
            page = Page.Game;
        }
        else if (Button(new Rect(100,600,900,70), "Görüşürüz abi")) page = Page.Game;
    }

    void Hud()
    {
        // Mini harita
        Panel(new Rect(30,30,200,200), new Color(.1f,.15f,.2f,.85f));
        System.Action<Vector3,Color> dot = (p,c) => Panel(new Rect(125 + p.x*1.4f, 125 - p.z*1.4f, 10,10), c);
        foreach (var w in walls) dot(w, Color.gray);
        dot(spots[job%4], Color.yellow); dot(bikes[selected].t.position, Color.cyan); dot(player.position, Color.red);
        Text(new Rect(30,240,500,40), "Tokluk %" + (int)food + "   Su %" + (int)water, 26, Color.black, TextAnchor.MiddleLeft);
        Text(new Rect(30,280,600,40), "Görev: sarı işaret, " + places[job%4], 26, Color.black, TextAnchor.MiddleLeft);
        Text(new Rect(1050,25,500,50), "Gün " + day + "  " + ((int)clock/60).ToString("00") + ":" + ((int)clock%60).ToString("00"), 36, Color.black, TextAnchor.MiddleRight);
        Text(new Rect(1050,75,500,60), money + " TL", 48, new Color(.1f,.4f,.1f), TextAnchor.MiddleRight);
        if (msgTime > 0) Text(new Rect(400,130,800,60), msg, 34, Color.black);
        if (Button(new Rect(700,20,200,60), "MENÜ")) { Save(); page = Page.Menu; }

        var c0 = stickFinger == -99 ? new Vector2(180,560) : (Vector2)stickStart;
        Panel(new Rect(c0.x-80,c0.y-80,160,160), new Color(0,0,0,.25f));
        Panel(new Rect(c0.x+stick.x*60-30,c0.y+stick.y*60-30,60,60), Color.white);

        string act = riding != null ? "İN" : Vector3.Distance(player.position, talker) < 3 ? "KONUŞ" : "BİN";
        if (Button(new Rect(1400,400,160,100), act, true)) Act();
        if (riding != null) {
            Button(GasRect, "GAZ", true); Button(BrakeRect, "FREN");
            if (Button(new Rect(1200,440,160,100), "KORNA")) audioSource.PlayOneShot(horn);
        }
    }

    void OnApplicationPause(bool paused) { if (paused) Save(); }
}
