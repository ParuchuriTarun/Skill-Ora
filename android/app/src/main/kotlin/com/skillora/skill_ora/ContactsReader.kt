package com.skillora.skill_ora

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.provider.ContactsContract
import androidx.core.content.ContextCompat

object ContactsReader {

    fun hasContactsPermission(context: Context): Boolean {
        return ContextCompat.checkSelfPermission(
            context,
            Manifest.permission.READ_CONTACTS
        ) == PackageManager.PERMISSION_GRANTED
    }

    fun readContacts(context: Context): Map<String, Any> {
        if (!hasContactsPermission(context)) {
            return mapOf(
                "hasPermission" to false,
                "contacts" to emptyList<Map<String, Any>>()
            )
        }

        val contacts = ArrayList<Map<String, Any>>()
        val seenKeys = HashSet<String>()

        val projection = arrayOf(
            ContactsContract.CommonDataKinds.Phone.CONTACT_ID,
            ContactsContract.CommonDataKinds.Phone.DISPLAY_NAME,
            ContactsContract.CommonDataKinds.Phone.NUMBER,
            ContactsContract.CommonDataKinds.Phone.STARRED
        )

        val cursor = context.contentResolver.query(
            ContactsContract.CommonDataKinds.Phone.CONTENT_URI,
            projection,
            null,
            null,
            "${ContactsContract.CommonDataKinds.Phone.STARRED} DESC, ${ContactsContract.CommonDataKinds.Phone.DISPLAY_NAME} ASC"
        )

        cursor?.use { c ->
            val idIdx = c.getColumnIndex(ContactsContract.CommonDataKinds.Phone.CONTACT_ID)
            val nameIdx = c.getColumnIndex(ContactsContract.CommonDataKinds.Phone.DISPLAY_NAME)
            val numIdx = c.getColumnIndex(ContactsContract.CommonDataKinds.Phone.NUMBER)
            val starIdx = c.getColumnIndex(ContactsContract.CommonDataKinds.Phone.STARRED)

            while (c.moveToNext()) {
                val id = if (idIdx >= 0) c.getString(idIdx) ?: "" else ""
                val name = if (nameIdx >= 0) c.getString(nameIdx)?.trim() ?: "" else ""
                val number = if (numIdx >= 0) c.getString(numIdx)?.trim() ?: "" else ""
                val starred = if (starIdx >= 0) c.getInt(starIdx) == 1 else false

                if (name.isEmpty() || number.isEmpty()) continue
                val normalized = number.replace(Regex("[^0-9+]"), "")
                val dedupeKey = "$name|$normalized"
                if (!seenKeys.add(dedupeKey)) continue

                contacts.add(
                    mapOf(
                        "id" to id,
                        "name" to name,
                        "phone" to number,
                        "starred" to starred
                    )
                )
            }
        }

        return mapOf(
            "hasPermission" to true,
            "contacts" to contacts
        )
    }
}
