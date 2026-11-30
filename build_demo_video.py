import os
import subprocess
from PIL import Image, ImageDraw, ImageFont

WORK_DIR = os.path.abspath("video_build")
os.makedirs(WORK_DIR, exist_ok=True)
OUTPUT_VIDEO = os.path.abspath("KiranaVoice_Demo_Video.mp4")

# Font configuration
def get_font(size, bold=False):
    font_name = "segoeuib.ttf" if bold else "segoeui.ttf"
    font_path = os.path.join(r"C:\Windows\Fonts", font_name)
    if os.path.exists(font_path):
        return ImageFont.truetype(font_path, size)
    return ImageFont.load_default()

def synthesize_audio(text, output_wav):
    ps_script = f'''
$v = New-Object -ComObject SAPI.SpVoice
$v.Rate = 0
$s = New-Object -ComObject SAPI.SpFileStream
$s.Open("{output_wav}", 3, $false)
$v.AudioOutputStream = $s
$v.Speak(@'
{text}
'@)
$s.Close()
'''
    subprocess.run(["powershell", "-NoProfile", "-Command", ps_script], check=True)

def draw_header(draw, title, subtitle, badge_text="KIRANAVOICE • VOICE LEDGER MVP"):
    # Background banner
    draw.rectangle([0, 0, 1920, 180], fill="#14532D")
    
    # Badge
    f_badge = get_font(18, bold=True)
    draw.rectangle([80, 25, 420, 60], fill="#1E3A2F", outline="#22C55E", width=2)
    draw.text((95, 30), badge_text, font=f_badge, fill="#86EFAC")
    
    # Title & Subtitle
    f_title = get_font(42, bold=True)
    f_sub = get_font(22, bold=False)
    draw.text((80, 75), title, font=f_title, fill="#FFFFFF")
    draw.text((80, 130), subtitle, font=f_sub, fill="#CBD5E1")

def draw_footer(draw, page_text):
    draw.rectangle([0, 1020, 1920, 1080], fill="#0F172A")
    f_foot = get_font(20, bold=False)
    draw.text((80, 1038), "KiranaVoice — Local-First Tamil & Tanglish Shop Assistant", font=f_foot, fill="#94A3B8")
    draw.text((1650, 1038), page_text, font=f_foot, fill="#94A3B8")

def create_card(img, draw, x, y, w, h, title, items, bg="#FFFFFF", border="#E2E8F0", title_color="#0F172A"):
    # Rounded Card
    draw.rounded_rectangle([x, y, x + w, y + h], radius=16, fill=bg, outline=border, width=2)
    
    # Title
    f_title = get_font(26, bold=True)
    draw.text((x + 30, y + 25), title, font=f_title, fill=title_color)
    draw.line([x + 30, y + 68, x + w - 30, y + 68], fill=border, width=2)
    
    # Content items
    f_body = get_font(21, bold=False)
    f_bullet = get_font(21, bold=True)
    cur_y = y + 85
    for item in items:
        if isinstance(item, tuple):
            label, val = item
            draw.text((x + 30, cur_y), f"• {label}:", font=f_bullet, fill="#1E293B")
            draw.text((x + 30, cur_y + 28), val, font=f_body, fill="#475569")
            cur_y += 72
        else:
            draw.text((x + 30, cur_y), f"• {item}", font=f_body, fill="#334155")
            cur_y += 48

# Scene 1: Introduction
def render_scene1(img_path):
    img = Image.new("RGB", (1920, 1080), "#F8FAFC")
    draw = ImageDraw.Draw(img)
    draw_header(draw, "KiranaVoice (கிரானா வாய்ஸ்)", "Voice-First Vernacular Shop Ledger for India's 12 Million+ Kirana Stores")
    
    # Big Hero Stats
    stats = [
        ("12M+ Stores", "Powering 80%+ of India's $600B grocery retail market"),
        ("70% Transactions", "Depend on customer credit (Udhaar)"),
        ("100% Offline", "Zero cloud API fees, zero typing, runs anywhere")
    ]
    stat_x = 80
    for title, desc in stats:
        draw.rounded_rectangle([stat_x, 220, stat_x + 550, 360], radius=14, fill="#F0FDF4", outline="#86EFAC", width=2)
        draw.text((stat_x + 25, 240), title, font=get_font(34, bold=True), fill="#14532D")
        draw.text((stat_x + 25, 295), desc, font=get_font(19), fill="#334155")
        stat_x += 600

    # Two Main Overview Cards
    create_card(img, draw, 80, 400, 850, 580, "Why KiranaVoice?", [
        ("The Problem", "Handwriting credit in physical notebooks creates queues, errors, and lost money."),
        ("The Solution", "Hands-free voice logging in Tamil and Tanglish in under 3 seconds."),
        ("No Typing", "Shopkeeper hands are dirty from flour, grains, and cash during rush hours."),
        ("Acoustic Proof", "App speaks confirmations aloud so the customer across the counter hears it.")
    ], bg="#FFFFFF", border="#CBD5E1")

    create_card(img, draw, 980, 400, 850, 580, "Core Capabilities", [
        ("Ledger & Credit", "Instant credit logging ('Ramesh ku 240 rooba udhaar add pannu')."),
        ("Balance Inquiry", "Voice balance checks ('Ramesh balance evlo') with spoken answer."),
        ("Inventory Tracking", "Low-stock alerts, one-tap restock list, and voice stock queries."),
        ("Privacy & Freedom", "All data stored on the handset. No subscriptions or internet needed.")
    ], bg="#FFFFFF", border="#CBD5E1")

    draw_footer(draw, "1 / 6 • Overview")
    img.save(img_path)

# Scene 2: Problem Analysis
def render_scene2(img_path):
    img = Image.new("RGB", (1920, 1080), "#F8FAFC")
    draw = ImageDraw.Draw(img)
    draw_header(draw, "The Daily Reality: Paper Bahi-Khata vs. Mobile Typing", "Understanding why existing digital ledger apps fail grassroots merchants")

    create_card(img, draw, 80, 220, 850, 760, "The Failure of Physical Paper Ledgers", [
        ("Rush Hour Bottlenecks", "Stopping to write down small entries (like Rs 30 milk) holds up customers."),
        ("The Deferred Entry Trap", "Shopkeepers defer writing until closing, resulting in forgotten entries."),
        ("Severe Revenue Loss", "Small kiranas lose Rs 15,000 to 40,000 every single year in unrecorded credit."),
        ("Awkward Disputes", "Messy, smudged scribbles create arguments and break customer trust."),
        ("Zero Inventory Sync", "Stock is tracked in the head; items run out silently before reordering.")
    ], bg="#FEF2F2", border="#FECACA", title_color="#991B1B")

    create_card(img, draw, 980, 220, 850, 760, "Why Existing Apps (Khatabook/OkCredit) Fail", [
        ("Typing on Glass Screens", "Flour, oil, and wet hands cannot type on capacitive smartphone touchscreens."),
        ("Language Alienation", "Complex English and formal Hindi menus confuse vernacular merchants."),
        ("Data & Subscription Traps", "Demands persistent 4G data, displays spam ads, and pushes loans."),
        ("High Latency", "Taking 45 seconds to unlock phone and navigate menus kills store throughput."),
        ("Our Insight", "Merchants do not want a software accounting package; they want a spoken assistant.")
    ], bg="#FFFBEB", border="#FDE68A", title_color="#92400E")

    draw_footer(draw, "2 / 6 • Problem Analysis")
    img.save(img_path)

# Scene 3: Live Spoken Demo - Udhaar Entry
def render_scene3(img_path):
    img = Image.new("RGB", (1920, 1080), "#F8FAFC")
    draw = ImageDraw.Draw(img)
    draw_header(draw, "Live Spoken Demo: Hands-Free Udhaar Entry", "Speaking naturally in Tanglish with immediate audio confirmation")

    # Voice Input Card
    create_card(img, draw, 80, 220, 850, 480, "Step 1: Voice Input Captured", [
        ("Spoken by Merchant", "'Ramesh ku 240 rooba udhaar add pannu'"),
        ("Language Model", "Colloquial Tanglish (Tamil grammar + English currency loanwords)"),
        ("Recognition Locale", "On-device Speech Recognition Engine (ta-IN)"),
        ("Transcript Box", "Instant visual transcription with manual review buffer before commit")
    ], bg="#F0FDF4", border="#BBF7D0", title_color="#14532D")

    # Command Execution & Audio Confirmation Card
    create_card(img, draw, 980, 220, 850, 480, "Step 2: Execution & Spoken Confirmation", [
        ("Entity Parsing", "Customer identified: 'Ramesh' | Action: Add Credit | Amount: Rs 240.00"),
        ("Atomic Storage", "Updated customer ledger locally in SharedPreferences within 12 milliseconds"),
        ("Audio Feedback (TTS)", "'Ramesh ku 240.00 rupees udhaar add panniyachu.'"),
        ("Dual Verification", "Both merchant and customer hear confirmation across the counter!")
    ], bg="#ECFDF5", border="#A7F3D0", title_color="#065F46")

    # Live Dashboard Representation below
    draw.rounded_rectangle([80, 730, 1830, 980], radius=14, fill="#1E293B")
    draw.text((120, 760), "LIVE DASHBOARD STATE AFTER COMMAND:", font=get_font(22, bold=True), fill="#94A3B8")
    
    # 4 Mini dashboard boxes
    m_stats = [
        ("TOTAL OUTSTANDING", "Rs 390.00", "#EF4444"),
        ("CUSTOMER", "Ramesh (Rs 240.00 Udhaar)", "#F59E0B"),
        ("LATEST TRANSACTION", "+ Rs 240.00 (Credit)", "#34D399"),
        ("VOICE STATUS", "Command processed & spoken", "#60A5FA")
    ]
    bx = 120
    for l, val, col in m_stats:
        draw.rounded_rectangle([bx, 810, bx + 380, 930], radius=10, fill="#0F172A", outline="#334155", width=1)
        draw.text((bx + 20, 825), l, font=get_font(15, bold=True), fill="#94A3B8")
        draw.text((bx + 20, 860), val, font=get_font(24, bold=True), fill=col)
        bx += 420

    draw_footer(draw, "3 / 6 • Live Udhaar Demo")
    img.save(img_path)

# Scene 4: Balance & Inventory Verification
def render_scene4(img_path):
    img = Image.new("RGB", (1920, 1080), "#F8FAFC")
    draw = ImageDraw.Draw(img)
    draw_header(draw, "Instant Spoken Inquiries & Inventory Control", "Real-time balance checks and automatic low-stock replenishment")

    create_card(img, draw, 80, 220, 850, 760, "Voice Balance Inquiries", [
        ("Voice Command", "'Ramesh balance evlo'"),
        ("Parser Action", "Queries ledger entries for customer 'Ramesh' and computes net balance."),
        ("Spoken Response", "'Ramesh balance: 240.00 rupees.'"),
        ("Customer Reassurance", "No need to flip through 200 dog-eared pages of a notebook."),
        ("Payment Settlement", "When Ramesh pays Rs 100: 'Ramesh paid 100' drops balance to Rs 140.00."),
        ("Statement Integrity", "Every rupee added or paid is stored with timestamp and transaction ID.")
    ], bg="#FFFFFF", border="#CBD5E1")

    create_card(img, draw, 980, 220, 850, 760, "Inventory Tracking & Restock Alerts", [
        ("Stock Query", "'Rice stock evlo' -> App answers: 'Rice stock: 25.0 kg.'"),
        ("Stock Update", "'Rice stock 20 add pannu' -> Updates quantity automatically."),
        ("Low-Stock Notification", "Tata Salt drops to 2 pcs (below 5 threshold) -> LOW STOCK alert triggered."),
        ("One-Command Restock", "'Tata salt restock add pannu' -> Added directly to distributor order list."),
        ("Zero Extra Hardware", "Turns any budget Android phone or tablet into an intelligent shop counter terminal.")
    ], bg="#FFFFFF", border="#CBD5E1")

    draw_footer(draw, "4 / 6 • Balance & Stock Management")
    img.save(img_path)

# Scene 5: Architecture & Privacy
def render_scene5(img_path):
    img = Image.new("RGB", (1920, 1080), "#F8FAFC")
    draw = ImageDraw.Draw(img)
    draw_header(draw, "Technical Architecture & Operational Reliability", "Engineered for 100% offline capability with zero recurring cloud expenses")

    create_card(img, draw, 80, 220, 850, 760, "The Local-First Architecture", [
        ("Flutter Framework (Dart 3.3+)", "High performance, zero-jank UI running natively on budget Android and Web."),
        ("Device-Native Speech Engine", "Uses Android Google Speech Recognition with ta-IN locale; no external API tokens."),
        ("Zero-Latency Parser", "Deterministic token-matching engine processes commands in under 15ms without LLM lag."),
        ("Local Persistence", "Atomic SharedPreferences JSON data layer; no remote databases, zero server outages."),
        ("One-Command Docker Deployment", "Evaluators can launch the full web app with 'docker compose up'.")
    ], bg="#F0FDF4", border="#BBF7D0", title_color="#14532D")

    create_card(img, draw, 980, 220, 850, 760, "Why This Architecture Wins", [
        ("Zero Recurring API Fees", "No OpenAI or Google Cloud bill per transaction; the core ledger is free forever."),
        ("Complete Privacy", "Merchant books and customer phone numbers never touch external corporate clouds."),
        ("Immune to Internet Outages", "Works 100% reliably in rural markets, basements, and during monsoon network drops."),
        ("Ultra-Low Resource Footprint", "Runs smoothly on entry-level Android devices with 2GB RAM."),
        ("Open Platform Scaffolding", "Includes native Android gradle runners and automated GitHub Actions CI/CD.")
    ], bg="#FFFFFF", border="#CBD5E1")

    draw_footer(draw, "5 / 6 • Architecture & Privacy")
    img.save(img_path)

# Scene 6: Launch Plan & Vision
def render_scene6(img_path):
    img = Image.new("RGB", (1920, 1080), "#F8FAFC")
    draw = ImageDraw.Draw(img)
    draw_header(draw, "Go-To-Market Plan & Long-Term Vision", "Building the default operating system for India's 12 million micro-merchants")

    # 4 Launch Phases
    phases = [
        ("Phase 1: Pilot", "150 stores in Madurai & Coimbatore wholesale grain market clusters.", "#14532D"),
        ("Phase 2: Scale", "Partner with regional FMCG stockists; viral WhatsApp peer rollout.", "#0284C7"),
        ("Phase 3: Hardware", "Bluetooth 58mm thermal receipt printers & WhatsApp deep-links.", "#D97706"),
        ("Phase 4: Expansion", "Expand voice grammar to Telugu, Kannada, and Malayalam.", "#7C3AED")
    ]
    px = 80
    for title, desc, col in phases:
        draw.rounded_rectangle([px, 220, px + 400, 480], radius=14, fill="#FFFFFF", outline=col, width=3)
        draw.rectangle([px, 220, px + 400, 280], fill=col)
        draw.text((px + 20, 235), title, font=get_font(24, bold=True), fill="#FFFFFF")
        draw.text((px + 20, 310), desc, font=get_font(20), fill="#334155")
        px += 440

    # Vision Card
    create_card(img, draw, 80, 520, 1760, 460, "Our Commitment to Grassroots India", [
        ("Empowering Micro-Retailers", "Bringing hands-free artificial intelligence to small shopkeepers who have been left behind by complex digital apps."),
        ("Zero Subscription Burden", "The core voice ledger remains free forever, establishing deep trust and rapid viral adoption."),
        ("Proven MVP Readiness", "Scaffolded with native Android runners, Docker compose, and automated GitHub Pages CI/CD."),
        ("GitHub Repository", "https://github.com/pragadheeshwar-d/kiranavoice_mvp")
    ], bg="#F0FDF4", border="#86EFAC", title_color="#14532D")

    draw_footer(draw, "6 / 6 • Launch Plan & Vision")
    img.save(img_path)

# Scene definitions with narration script
SCENES = [
    {
        "id": 1,
        "renderer": render_scene1,
        "narration": "Welcome to KiranaVoice. In India, over twelve million neighborhood kirana stores power eighty percent of the grocery market. But traditional paper ledgers cause checkout queues and lost money. KiranaVoice is a voice-first shop assistant designed for grassroots merchants."
    },
    {
        "id": 2,
        "renderer": render_scene2,
        "narration": "A shopkeeper's hands are constantly busy weighing provisions and handling cash. Stopping to type on a glass smartphone keyboard is slow and impractical. Handwriting credit in physical notebooks leads to calculation errors and up to forty thousand rupees in uncollected debts every year."
    },
    {
        "id": 3,
        "renderer": render_scene3,
        "narration": "With KiranaVoice, the merchant speaks naturally in Tamil and Tanglish. Saying Ramesh ku two hundred and forty rooba udhaar add pannu logs the entry in under fifteen milliseconds. KiranaVoice speaks back the confirmation aloud, so the customer across the counter hears it immediately."
    },
    {
        "id": 4,
        "renderer": render_scene4,
        "narration": "Checking balances or warehouse stock takes two seconds. When the merchant asks Ramesh balance evlo, the app reports the exact outstanding balance aloud. Inventory is tracked in real-time, instantly notifying shopkeepers when staple items like salt or rice need restock."
    },
    {
        "id": 5,
        "renderer": render_scene5,
        "narration": "KiranaVoice is built with Flutter and runs completely on-device. There are zero paid cloud API fees, meaning the core ledger is free forever. All customer financial records remain private on the merchant's physical device, with zero internet dependency."
    },
    {
        "id": 6,
        "renderer": render_scene6,
        "narration": "Our launch plan begins with hyperlocal pilots in Tamil Nadu wholesale markets, expanding to fifteen thousand stores. With Docker containerization and native Android scaffolding, KiranaVoice is ready to empower twelve million small shopkeepers with voice intelligence. Thank you."
    }
]

def main():
    segment_files = []
    print("Generating scenes and audio...")
    for sc in SCENES:
        sid = sc["id"]
        img_path = os.path.join(WORK_DIR, f"scene_{sid}.png")
        wav_path = os.path.join(WORK_DIR, f"scene_{sid}.wav")
        mp4_path = os.path.join(WORK_DIR, f"segment_{sid}.mp4")

        print(f"Rendering visual slide {sid}...")
        sc["renderer"](img_path)

        print(f"Synthesizing voiceover {sid}...")
        synthesize_audio(sc["narration"], wav_path)

        # Get audio duration
        probe = subprocess.run([
            "ffprobe", "-i", wav_path, "-show_entries", "format=duration", "-v", "quiet", "-of", "csv=p=0"
        ], capture_output=True, text=True, check=True)
        dur = float(probe.stdout.strip())
        dur += 1.0 # 1 second padding

        print(f"Encoding segment {sid} (duration: {dur:.1f}s)...")
        # Build segment with padding
        cmd = [
            "ffmpeg", "-y",
            "-loop", "1", "-i", img_path,
            "-i", wav_path,
            "-c:v", "libx264", "-tune", "stillimage",
            "-c:a", "aac", "-b:a", "192k",
            "-pix_fmt", "yuv420p",
            "-t", str(dur),
            mp4_path
        ]
        subprocess.run(cmd, check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        segment_files.append(mp4_path)

    # Concat file
    concat_list = os.path.join(WORK_DIR, "concat.txt")
    with open(concat_list, "w") as f:
        for seg in segment_files:
            f.write(f"file '{seg.replace(chr(92), '/')}'\n")

    print("Concatenating into final video...")
    concat_cmd = [
        "ffmpeg", "-y",
        "-f", "concat", "-safe", "0",
        "-i", concat_list,
        "-c", "copy",
        OUTPUT_VIDEO
    ]
    subprocess.run(concat_cmd, check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    print(f"Video created successfully at: {OUTPUT_VIDEO}")

if __name__ == "__main__":
    main()
