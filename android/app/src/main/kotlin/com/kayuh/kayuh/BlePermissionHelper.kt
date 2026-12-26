package com.kayuh.kayuh

import android.Manifest
import android.app.Activity
import android.bluetooth.BluetoothManager
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.plugin.common.MethodChannel

class BlePermissionHelper(private val activity: Activity) {
    companion object {
        const val REQ_BLE_PERMS = 4101
        const val REQ_ENABLE_BT = 4102
    }

    private var pendingResult: MethodChannel.Result? = null

    fun ensureBluetoothReady(result: MethodChannel.Result) {
        if (pendingResult != null) {
            result.error("BUSY", "Permintaan Bluetooth sedang diproses", null)
            return
        }
        pendingResult = result
        val missing = missingPermissions()
        if (missing.isNotEmpty()) {
            ActivityCompat.requestPermissions(
                activity,
                missing.toTypedArray(),
                REQ_BLE_PERMS,
            )
            return
        }
        checkAndEnableBluetooth()
    }

    private fun missingPermissions(): List<String> {
        val required = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            listOf(
                Manifest.permission.BLUETOOTH_SCAN,
                Manifest.permission.BLUETOOTH_CONNECT,
            )
        } else {
            listOf(Manifest.permission.ACCESS_FINE_LOCATION)
        }
        return required.filter {
            ContextCompat.checkSelfPermission(activity, it) !=
                PackageManager.PERMISSION_GRANTED
        }
    }

    private fun checkAndEnableBluetooth() {
        val manager =
            activity.getSystemService(Context.BLUETOOTH_SERVICE) as? BluetoothManager
        val adapter = manager?.adapter
        if (adapter == null) {
            finishWith("NO_BLUETOOTH")
            return
        }
        if (adapter.isEnabled) {
            finishWith("OK")
            return
        }
        try {
            val intent = Intent(android.bluetooth.BluetoothAdapter.ACTION_REQUEST_ENABLE)
            @Suppress("DEPRECATION")
            activity.startActivityForResult(intent, REQ_ENABLE_BT)
        } catch (_: SecurityException) {
            finishWith("PERMISSION_DENIED")
        }
    }

    fun onRequestPermissionsResult(
        requestCode: Int,
        grantResults: IntArray,
    ): Boolean {
        if (requestCode != REQ_BLE_PERMS) return false
        val allGranted = grantResults.isNotEmpty() &&
            grantResults.all { it == PackageManager.PERMISSION_GRANTED }
        if (!allGranted) {
            finishWith("PERMISSION_DENIED")
            return true
        }
        checkAndEnableBluetooth()
        return true
    }

    fun onActivityResult(requestCode: Int, resultCode: Int): Boolean {
        if (requestCode != REQ_ENABLE_BT) return false
        if (resultCode == Activity.RESULT_OK) {
            finishWith("OK")
        } else {
            finishWith("BT_OFF")
        }
        return true
    }

    private fun finishWith(status: String) {
        val r = pendingResult
        pendingResult = null
        r?.success(status)
    }
}
