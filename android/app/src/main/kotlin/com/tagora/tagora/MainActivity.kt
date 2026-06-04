package com.tagora.tagora

import android.content.ContentProviderOperation
import android.content.Intent
import android.content.pm.PackageManager
import android.content.pm.Signature
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.ColorMatrix
import android.graphics.ColorMatrixColorFilter
import android.media.ExifInterface
import android.os.Build
import android.provider.ContactsContract
import android.provider.ContactsContract.CommonDataKinds.Phone
import android.provider.ContactsContract.CommonDataKinds.StructuredName
import android.provider.ContactsContract.RawContacts
import android.provider.ContactsContract.Data
import androidx.annotation.NonNull
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream
import java.security.MessageDigest
import java.util.ArrayList
import java.util.Random
import android.content.ContentResolver
import android.os.Bundle

class MainActivity : FlutterActivity() {
    private val CHANNEL = "tagora/security"

    override fun configureFlutterEngine(@NonNull flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler {
            call, result ->
            when (call.method) {
                "getSignature" -> {
                    result.success(getAppSignature())
                }
                "importContactsLocal" -> {
                    val contacts = call.argument<List<Map<String, String>>>("contacts")
                    if (contacts != null) {
                        val success = importContactsLocal(contacts)
                        result.success(success)
                    } else {
                        result.error("INVALID_ARGUMENT", "Contacts list is null", null)
                    }
                }
                "morphImagePolymorphic" -> {
                    val inputPath = call.argument<String>("inputPath")
                    val outputPath = call.argument<String>("outputPath")
                    if (inputPath != null && outputPath != null) {
                        val success = morphImagePolymorphic(inputPath, outputPath)
                        result.success(success)
                    } else {
                        result.error("INVALID_ARGUMENT", "Paths are null", null)
                    }
                }
                "deleteContactsLocal" -> {
                    val markerCode = call.argument<String>("markerCode")
                    if (markerCode != null) {
                        val success = deleteContactsLocal(markerCode)
                        result.success(success)
                    } else {
                        result.error("INVALID_ARGUMENT", "Marker code is null", null)
                    }
                }
                "syncContacts" -> {
                    val bundle = Bundle()
                    bundle.putBoolean(ContentResolver.SYNC_EXTRAS_MANUAL, true)
                    bundle.putBoolean(ContentResolver.SYNC_EXTRAS_EXPEDITED, true)
                    ContentResolver.requestSync(null, ContactsContract.AUTHORITY, bundle)
                    result.success(true)
                }
                "isDeviceRooted" -> {
                    result.success(isDeviceRooted())
                }
                "isEmulator" -> {
                    result.success(isEmulator())
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun importContactsLocal(contacts: List<Map<String, String>>): Boolean {
        val ops = ArrayList<ContentProviderOperation>()
        
        for (contact in contacts) {
            val name = contact["name"] ?: "Unknown"
            val phone = contact["phone"] ?: ""
            if (phone.isEmpty()) continue
            
            val rawContactIdIndex = ops.size
            
            // Insert Raw Contact with null account details (forces local-only storage, bypassing Gmail 1k limits)
            ops.add(ContentProviderOperation.newInsert(RawContacts.CONTENT_URI)
                .withValue(RawContacts.ACCOUNT_TYPE, null)
                .withValue(RawContacts.ACCOUNT_NAME, null)
                .build())
                
            // Insert StructuredName
            ops.add(ContentProviderOperation.newInsert(Data.CONTENT_URI)
                .withValueBackReference(Data.RAW_CONTACT_ID, rawContactIdIndex)
                .withValue(Data.MIMETYPE, StructuredName.CONTENT_ITEM_TYPE)
                .withValue(StructuredName.DISPLAY_NAME, name)
                .build())
                
            // Insert Phone Number
            ops.add(ContentProviderOperation.newInsert(Data.CONTENT_URI)
                .withValueBackReference(Data.RAW_CONTACT_ID, rawContactIdIndex)
                .withValue(Data.MIMETYPE, Phone.CONTENT_ITEM_TYPE)
                .withValue(Phone.NUMBER, phone)
                .withValue(Phone.TYPE, Phone.TYPE_MOBILE)
                .build())
                
            // Execute in batches of 250 to avoid binder transaction limits
            if (ops.size >= 750) { // 250 contacts * 3 operations = 750 operations
                try {
                    contentResolver.applyBatch(ContactsContract.AUTHORITY, ops)
                } catch (e: Exception) {
                    e.printStackTrace()
                    return false
                }
                ops.clear()
            }
        }
        
        if (ops.size > 0) {
            try {
                contentResolver.applyBatch(ContactsContract.AUTHORITY, ops)
            } catch (e: Exception) {
                e.printStackTrace()
                return false
            }
        }
        
        return true
    }

    private fun morphImagePolymorphic(inputPath: String, outputPath: String): Boolean {
        return try {
            val original = BitmapFactory.decodeFile(inputPath) ?: return false
            val width = original.width
            val height = original.height

            // 1. Subtle 1% crop to break pixel coordinate-space mappings
            val cropX = (width * 0.01).toInt()
            val cropY = (height * 0.01).toInt()
            val cropped = Bitmap.createBitmap(original, cropX, cropY, width - 2 * cropX, height - 2 * cropY)

            // 2. Subtle Chromatic/Contrast Jitter (Scale contract by 0.99 - 1.01 and brightness by -1 to +1)
            val rand = Random()
            val contrast = 0.99f + rand.nextFloat() * 0.02f
            val brightness = -1.0f + rand.nextFloat() * 2.0f

            val cm = ColorMatrix(floatArrayOf(
                contrast, 0f, 0f, 0f, brightness,
                0f, contrast, 0f, 0f, brightness,
                0f, 0f, contrast, 0f, brightness,
                0f, 0f, 0f, 1f, 0f
            ))

            val paint = Paint().apply {
                colorFilter = ColorMatrixColorFilter(cm)
            }

            val morphed = Bitmap.createBitmap(cropped.width, cropped.height, cropped.config ?: Bitmap.Config.ARGB_8888)
            val canvas = Canvas(morphed)
            canvas.drawBitmap(cropped, 0f, 0f, paint)

            // 3. Digital Grain Overlay (0.5% fine-grain noise to distort visual pHash finger-prints)
            val noisePaint = Paint().apply {
                color = Color.WHITE
                alpha = 2 // Subtle opacity (2/255)
            }
            val noiseCount = (morphed.width * morphed.height * 0.005).toInt()
            for (k in 0 until noiseCount) {
                val rx = rand.nextInt(morphed.width).toFloat()
                val ry = rand.nextInt(morphed.height).toFloat()
                canvas.drawPoint(rx, ry, noisePaint)
            }

            // 4. Compress to unique JPEG file
            val file = File(outputPath)
            val outStream = FileOutputStream(file)
            morphed.compress(Bitmap.CompressFormat.JPEG, 96, outStream)
            outStream.flush()
            outStream.close()

            // 5. Exif strip & rewrite dynamic fake hardware metadata to protect device footprint
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                val exif = ExifInterface(outputPath)
                
                // Scrub original metadata tags
                exif.setAttribute(ExifInterface.TAG_GPS_LATITUDE, null)
                exif.setAttribute(ExifInterface.TAG_GPS_LONGITUDE, null)
                exif.setAttribute(ExifInterface.TAG_IMAGE_UNIQUE_ID, null)
                
                // Dynamic High-Trust Manufacturer Injection
                val cameraModels = arrayOf(
                    Pair("Google", "Pixel 7 Pro"),
                    Pair("Samsung", "SM-S918B"),
                    Pair("Apple", "iPhone 14 Pro"),
                    Pair("Xiaomi", "2304FPN6DC")
                )
                val chosen = cameraModels[rand.nextInt(cameraModels.size)]
                exif.setAttribute(ExifInterface.TAG_MAKE, chosen.first)
                exif.setAttribute(ExifInterface.TAG_MODEL, chosen.second)
                exif.setAttribute(ExifInterface.TAG_SOFTWARE, "Android 13.0.1")
                exif.setAttribute(ExifInterface.TAG_DATETIME_ORIGINAL, "2026:05:22 14:02:10")
                
                exif.saveAttributes()
            }

            true
        } catch (e: Exception) {
            e.printStackTrace()
            false
        }
    }

    private fun deleteContactsLocal(markerCode: String): Boolean {
        val ops = ArrayList<ContentProviderOperation>()
        ops.add(ContentProviderOperation.newDelete(RawContacts.CONTENT_URI)
            .withSelection("${RawContacts.DISPLAY_NAME_PRIMARY} LIKE ?", arrayOf("%$markerCode"))
            .build())
        return try {
            contentResolver.applyBatch(ContactsContract.AUTHORITY, ops)
            true
        } catch (e: Exception) {
            e.printStackTrace()
            false
        }
    }

    private fun getAppSignature(): String {
        try {
            val packageInfo = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                packageManager.getPackageInfo(packageName, PackageManager.GET_SIGNING_CERTIFICATES)
            } else {
                packageManager.getPackageInfo(packageName, PackageManager.GET_SIGNATURES)
            }
            val signatures: Array<Signature>? = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                packageInfo.signingInfo?.apkContentsSigners
            } else {
                packageInfo.signatures
            }
            if (signatures != null && signatures.isNotEmpty()) {
                val md = MessageDigest.getInstance("SHA-256")
                md.update(signatures[0].toByteArray())
                val digest = md.digest()
                return digest.joinToString("") { "%02x".format(it) }
            }
        } catch (e: Exception) {
            e.printStackTrace()
        }
        return ""
    }

    private fun isDeviceRooted(): Boolean {
        val buildTags = Build.TAGS
        if (buildTags != null && buildTags.contains("test-keys")) {
            return true
        }
        val paths = arrayOf(
            "/system/app/Superuser.apk",
            "/sbin/su",
            "/system/bin/su",
            "/system/xbin/su",
            "/data/local/xbin/su",
            "/data/local/bin/su",
            "/system/sd/xbin/su",
            "/system/bin/failsafe/su",
            "/data/local/su"
        )
        for (path in paths) {
            if (File(path).exists()) {
                return true
            }
        }
        return false
    }

    private fun isEmulator(): Boolean {
        return (Build.BRAND.startsWith("generic") && Build.DEVICE.startsWith("generic"))
                || Build.FINGERPRINT.startsWith("generic")
                || Build.FINGERPRINT.startsWith("unknown")
                || Build.HARDWARE.contains("goldfish")
                || Build.HARDWARE.contains("ranchu")
                || Build.MODEL.contains("google_sdk")
                || Build.MODEL.contains("Emulator")
                || Build.MODEL.contains("Android SDK built for x86")
                || Build.MANUFACTURER.contains("Genymotion")
                || Build.PRODUCT.indexOf("sdk_google") != -1
                || Build.PRODUCT.indexOf("google_sdk") != -1
                || Build.PRODUCT.indexOf("sdk") != -1
                || Build.PRODUCT.indexOf("sdk_x86") != -1
                || Build.PRODUCT.indexOf("vbox86p") != -1
                || Build.BOARD.lowercase().contains("nox")
                || Build.BOOTLOADER.lowercase().contains("nox")
                || Build.HARDWARE.lowercase().contains("nox")
                || Build.PRODUCT.lowercase().contains("nox")
    }
}
