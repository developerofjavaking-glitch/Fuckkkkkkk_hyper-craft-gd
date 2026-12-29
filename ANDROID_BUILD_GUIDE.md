# Hyper Craft — মোবাইল থেকে Godot ছাড়া APK বানানোর গাইড

**Game Name:** Hyper Craft
**Package Name:** `com.hypercraft.xmxxnm.bd`
**Build Method:** GitHub Actions (সম্পূর্ণ ফ্রি, কোনো পিসি বা Godot ইনস্টল লাগবে না)

## ধাপ ১: GitHub অ্যাকাউন্ট ও Repository তৈরি
1. মোবাইল ব্রাউজারে [github.com](https://github.com) খুলে লগইন করো (না থাকলে ফ্রি অ্যাকাউন্ট খোলো)।
2. ডান উপরের **`+`** আইকনে ট্যাপ করে **New repository** সিলেক্ট করো।
3. Repository name দাও: `HyperCraft` → **Public** রেখে **Create repository** চাপো।

## ধাপ ২: ফাইলগুলো আপলোড করা
এই ZIP ফাইলটি আগে মোবাইলে Extract করো। `HyperCraft/` ফোল্ডারের ভেতরের সব ফাইল GitHub Repository-র root-এ আপলোড করো:
- `project.godot`
- `export_presets.cfg`
- `assets/textures/` (`block_atlas.png`, `icon.png`, `logo_hypercraft.png`)
- `scenes/` (`lobby.tscn`, `main_world.tscn`)
- `scripts/` (সব `.gd` ফাইল)
- `.github/workflows/build-android.yml`

**জরুরি টিপস (মোবাইল ব্রাউজারের জন্য):**
GitHub মোবাইল ওয়েবসাইটে `.github` ফোল্ডার সরাসরি আপলোড না হলে:
1. Repository-তে **Add file → Create new file** চাপো।
2. ফাইলের নাম বক্সে ঠিক এভাবে লেখো: `.github/workflows/build-android.yml`
3. এই ZIP-এর ভেতরে থাকা `.github/workflows/build-android.yml` ফাইলের পুরো কোড কপি করে পেস্ট করো → **Commit changes** চাপো।

## ধাপ ৩: অটোমেটিক APK বিল্ড চালু করা
1. ফাইলগুলো আপলোড হয়ে গেলে **Actions** ট্যাবে যাও।
2. **Build Hyper Craft Android APK** ওয়ার্কফ্লো দেখা যাবে।
3. এটি নিজে থেকেই রান হবে (না হলে **Run workflow** বাটনে চাপো)।
4. প্রায় **৫–৮ মিনিট** অপেক্ষা করো। সবুজ টিক চিহ্ন (`✓`) এলে বিল্ড শেষ!

## ধাপ ৪: APK ডাউনলোড ও ইনস্টল
1. সম্পন্ন হওয়া বিল্ডে ট্যাপ করো।
2. নিচে **Artifacts** সেকশনে **`HyperCraft-Android-APK`** দেখতে পাবে — ট্যাপ করে ডাউনলোড করো।
3. ডাউনলোড হওয়া ZIP খুলে ভেতরের **`HyperCraft.apk`** মোবাইলে ইনস্টল করো।

## সমস্যা হলে (দ্রুত সমাধান)
- **Actions রান হচ্ছে না:** নিশ্চিত করো ফাইলের পাথ ঠিক `.github/workflows/build-android.yml` এবং Repository-র Settings → Actions → General এ *Read and write permissions* চালু আছে।
- **Build failed:** লাল ক্রসে ট্যাপ করে **Export Android APK** লগ দেখে নিও — সাধারণত কোনো ফাইল মিসিং থাকলে সেখানে নাম দেখায়।
