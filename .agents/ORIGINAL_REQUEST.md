# Original User Request

## Initial Request — 2026-06-23T11:15:59Z

**প্রজেক্টের বিবরণ:** 
২০২৬ সালের লেটেস্ট ডাটাবেস আর্কিটেকচার এবং Gamified UX/UI (বিশেষ করে ডুয়েলিঙ্গো স্টাইল) নিয়ে একটি বিশদ রিসার্চ রিপোর্ট তৈরি করা। এখানে ফোকাস থাকবে কীভাবে ফ্লাটার এবং ফায়ারবেস ব্যবহার করে কোনো লোডিং স্ক্রিন ছাড়াই সরাসরি ইউজারকে রেস বা স্কোয়াড পেজে নিয়ে যাওয়া যায়, এবং এর সম্ভাব্য বাগ বা ঝুঁকিগুলো কী কী হতে পারে।

ওয়ার্কিং ডিরেক্টরি: ~/teamwork_projects/squad_architecture_research
ইন্টিগ্রিটি মোড (Integrity mode): development

## রিকোয়ারমেন্টস (Requirements)

### R1. UX/UI এবং গ্যামিফিকেশন রিসার্চ (Literature Review)
টিমকে অবশ্যই `/literature-search-arxiv` স্কিল ব্যবহার করে গ্যামিফিকেশন, বিজনেস স্টাডি এবং ফেইলিয়ার স্টাডি নিয়ে পেপার খুঁজতে হবে। বিশেষ করে "Bottom bar navigation", "Seamless user entry", এবং "Facebook profile style bottom elements" এর ইউজার সাইকোলজি নিয়ে রিসার্চ করতে হবে।

### R2. ২০২৬ ফ্লাটার/ফায়ারবেস আর্কিটেকচার (Best Practices)
টিমকে অবশ্যই `/browser` সাবএজেন্ট ব্যবহার করে ইন্টারনেট থেকে ২০২৬ সালের লেটেস্ট ডাটাবেস ফেচিং প্যাটার্ন খুঁজতে হবে। লক্ষ্য হলো: ইউজার স্কোয়াড ট্যাবে ক্লিক করার সাথে সাথেই যেন কোনো চেকিং বা লোডিং ছাড়াই ডেটা (লিডারবোর্ড, মেম্বার লিস্ট, পজিশন) শো করে। এর জন্য লোকাল ক্যাশিং বা ফায়ারবেসের লেটেস্ট কোন মেথডগুলো (যেমন: Firestore data bundles, offline persistence, optimistic UI) সবচেয়ে কার্যকর তা বের করতে হবে।

### R3. ডাটাবেস সিকিউরিটি, বাগ এবং রিস্ক অ্যানালাইসিস
এই "no-loading" এবং ডিরেক্ট ফেচিং আর্কিটেকচার ব্যবহার করলে কী ধরনের বাগ, ডেটা সিঙ্কিং ইস্যু বা সিকিউরিটি রিস্ক হতে পারে তা ডেভেলপারদের আলোচনা থেকে খুঁজে বের করতে হবে এবং তার সমাধান দিতে হবে।

## অ্যাকসেপ্টেন্স ক্রাইটেরিয়া (Acceptance Criteria)

### অবজেক্টিভ চেকলিস্ট
- [ ] রিসার্চ রিপোর্টটি অবশ্যই squad_architecture_research_2026.md নামে সেভ করতে হবে।
- [ ] রিপোর্টে কমপক্ষে ৩টি রিয়েল রিসার্চ পেপার বা আর্টিকেলের রেফারেন্স থাকতে হবে।
- [ ] "Risks & Bugs" নামে আলাদা একটি সেকশন থাকতে হবে যেখানে ডাটাবেসের সম্ভাব্য সমস্যাগুলোর কথা বলা থাকবে।
- [ ] পুরো রিপোর্টটি অবশ্যই বাংলায় (Bengali Font) লিখতে হবে।

## Follow-up — 2026-06-23T12:19:25Z

# Teamwork Project Prompt

Implement a highly performant, Boom Beach-style top-down isometric 2D ocean race UI in Flutter for the Squad League. The ocean must use a lightweight, infinitely tiling seamless water texture or a GLSL shader to ensure 60fps performance on low-end devices without memory bloat. The system must parse the new JSON structure for ships from Remote Config, and visually represent 10 zones with floating buoys and an island on the right.

Working directory: g:\Desktop\pathfinderApp

## Requirements

### R1. Performant Isometric Ocean Rendering
Create an infinitely scrolling/repeating isometric ocean. Do NOT use massive images. Use a small seamless tiling spritesheet (ParallaxComponent in Flame) or a Fragment Shader (GLSL) to keep memory usage minimal and prevent hanging on low-end devices.

### R2. New Remote Config Ship JSON Parsing
Update `RemoteConfigService` to parse the new ship JSON structure:
`{ "ships": [ { "tier": 1, "rank": "D", "minXP": 0, "url": "..." } ] }`
Render these exact URLs dynamically as isometric sprites.

### R3. 10-Zone Visual System & League Islands
- The ocean space is continuous. Divide the space into 10 zones using floating isometric markers (e.g., glowing buoys or flags) sitting on the water.
- Position the squad ships horizontally in the correct zone based on their XP/League Summary.
- **League Islands:** The island on the far right (Zone 10) must be dynamic. Fetch the island URL from Remote Config based on the squad's current League (e.g., Bronze island, Silver island). As users promote to higher leagues, the destination island changes.

## Acceptance Criteria

### Visual Quality & Performance
- [ ] Ocean renders seamlessly without hanging or dropping frames (must use tiling or shaders).
- [ ] Ships correctly load the images from the new Remote Config JSON format and are positioned isometrically.
- [ ] 10 zones are clearly identifiable visually (e.g., through floating markers/buoys) and ships are placed accurately according to their XP.

## Follow-up — 2026-06-24T02:06:47Z

# টিমওয়ার্ক প্রজেক্ট প্রম্পট — ড্রাফট (Draft)

> স্ট্যাটাস: চূড়ান্ত অনুমোদনের অপেক্ষায় (Ready for launch)
> লক্ষ্য: প্রম্পট তৈরি → ইউজারের অনুমতি নেওয়া → teamwork_preview সাব-এজেন্টকে কাজটি বুঝিয়ে দেওয়া

একটি ফ্লাটার/ফায়ারবেস এডটেক অ্যাপ (Pathfinder) এর জন্য Duolingo-স্টাইলের একটি রিয়েল-টাইম লিগ এবং লিডারবোর্ড সিস্টেম তৈরি করতে হবে। এই সিস্টেমে ডাইনামিক উইকলি লিগ অ্যাসাইনমেন্ট, ইন্ডাস্ট্রি-স্ট্যান্ডার্ড কস্ট-অপটিমাইজেশন (Cost-optimization) এবং স্কোয়াডের টোটাল এক্সপির ওপর ভিত্তি করে নৌকার অটোমেটিক আপগ্রেড করার সিস্টেম থাকতে হবে। ফায়ারবেস ব্যাকএন্ড (Cloud Functions/Rules) এবং ফ্লাটার ফ্রন্টএন্ড উভয়ের কাজ করতে হবে।

ওয়ার্কিং ডিরেক্টরি: ~/teamwork_projects/pathfinder_league_system
ইন্টিগ্রিটি মোড (Integrity mode): development

## রিকোয়ারমেন্টস (Requirements)

### R1. "সিঙ্গেল ডকুমেন্ট মাইক্রো-লিগ" ডাটা স্ট্রাকচার (সর্বোচ্চ ১০ স্কোয়াড)
বাজেট ২০ ডলার/১০ হাজার ইউজার মেইনটেইন করার জন্য হুবহু NoSQL Micro-League আর্কিটেকচার ফলো করতে হবে:
- **কালেকশন:** `leagues`
- **ডকুমেন্ট স্ট্রাকচার:** 
  ```json
  {
    "leagueId": "string",
    "tier": "string",
    "status": "active | completed",
    "memberCount": "number", // সর্বোচ্চ 10 হবে
    "endDate": "timestamp",
    "squads": {
      "squadId1": {
        "name": "string",
        "weeklyXP": "number",
        "shipUrl": "string",
        "totalLifetimeXP": "number"
      }
    }
  }
  ```

### R2. ম্যাচমেকিং অ্যালগরিদম (Dynamic Assignment)
যখন কোনো ইউজার সপ্তাহে প্রথমবার গেম খেলবে:
1. ফায়ারবেসে একটি কুয়েরি (Query) রান হবে: `leagues` কালেকশনে যেখানে `tier == user.tier`, `status == "active"`, এবং `memberCount < 10`। **(অবশ্যই `.limit(1)` ব্যবহার করতে হবে যেন পুরো ডাটাবেস সার্চ না করে মাত্র ১টি ডকুমেন্ট রিড করেই ফায়ারবেস রেজাল্ট দিয়ে দেয়। এটি একদম ফ্রি-এর মতো কাজ করে!)**
2. যদি এরকম কোনো লিগ পাওয়া যায়, তবে Firestore Transaction ব্যবহার করে স্কোয়াডটিকে ওই লিগের `squads` ম্যাপে যোগ করতে হবে এবং `memberCount` ১ বাড়িয়ে দিতে হবে।
3. যদি এরকম কোনো ফাঁকা লিগ না পাওয়া যায়, তবে নতুন একটি লিগ ডকুমেন্ট তৈরি করতে হবে।

### R3. ক্লায়েন্ট-সাইড র্যাংক/জোন ক্যালকুলেশন (Zero Write Cost)
**জরুরি নির্দেশ:** ডাটাবেসে কোনোভাবেই `zone` বা র্যাংক সেভ করা যাবে কননা। যখন কোনো স্কোয়াড পয়েন্ট পাবে, তখন শুধুমাত্র তাদের `weeklyXP` ফিল্ডটি `FieldValue.increment()` দিয়ে আপডেট করতে হবে। ফ্লাটার অ্যাপ যখন `onSnapshot` দিয়ে ডাটা শুনবে, তখন অ্যাপ নিজেই ১০টি স্কোয়াডকে তাদের পয়েন্ট অনুযায়ী (Descending) সাজিয়ে র্যাংক বা জোন ক্যালকুলেট করে নেবে। এর ফলে ডাটাবেসে Write Cost ৯৯% কমে যাবে।

### R4. ডাইনামিক স্কোয়াড শিপ আপগ্রেড
নৌকার ছবি এবং `minXP` এর একটি কনফিগারেশন মেইনটেইন করতে হবে। যখন কোনো স্কোয়াডের টোটাল এক্সপি (total lifetime XP) কোনো নতুন লেভেলে পৌঁছাবে, তখন তাদের নৌকার URL ডাটাবেসে অটোমেটিকভাবে আপডেট করে দিতে হবে যেন লিডারবোর্ড এবং রেসিং ম্যাপে সাথে সাথেই নতুন নৌকা দেখা যায়।

## অ্যাকসেপ্টেন্স ক্রাইটেরিয়া (Acceptance Criteria)

### ভেরিফিকেশন: কস্ট-অপটিমাইজেশন আর্কিটেকচার
- [ ] একটি টেস্ট স্ক্রিপ্ট ভেরিফাই করবে যে লিগগুলো আলাদা সাব-কালেকশনের বদলে একটিমাত্র ডকুমেন্টের ভেতরে ম্যাপ হিসেবে সেভ হচ্ছে।
- [ ] এমুলেটরে ১০০০টি এক্সপি আপডেট সিমুলেট করলে ডাটাবেসে ঠিক ১০০০টি Write অপারেশন হতে হবে (র্যাংক বদলানোর জন্য অতিরিক্ত কোনো Write হওয়া যাবে না)।

### ভেরিফিকেশন: ডাইনামিক অ্যাসাইনমেন্ট (ম্যাচমেকিং)
- [ ] এমুলেটরে ১২টি স্কোয়াডকে প্রথমবার গেম খেলিয়ে টেস্ট করতে হবে যে তারা ২টি আলাদা লিগে ভাগ হয়ে গেছে (প্রথমটিতে ১০ জন এবং দ্বিতীয়টিতে ২ জন)। 

### ভেরিফিকেশন: ডাইনামিক আপগ্রেড
- [ ] টেস্ট স্ক্রিপ্টে কোনো স্কোয়াডের এক্সপি বাড়িয়ে `minXP` পার করালে ডাটাবেসে তাদের `shipUrl` নতুন নৌকার ছবিতে পরিবর্তন হতে হবে।
