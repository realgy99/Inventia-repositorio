package com.example.inventia;

import android.content.Intent;
import android.content.SharedPreferences;
import android.os.Bundle;
import android.widget.Button;
import android.widget.CheckBox;
import android.widget.EditText;
import android.widget.Toast;

import androidx.appcompat.app.AppCompatActivity;

public class MainActivity extends AppCompatActivity {

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        setContentView(R.layout.activity_main);

        Button btnCrearCuenta = findViewById(R.id.btn_crear_cuenta);
        EditText etCorreo = findViewById(R.id.et_correo);
        EditText etContrasena = findViewById(R.id.et_contraseña);
        CheckBox cbMantenerSesion = findViewById(R.id.cb_mantener_sesion);
        Button btnEntrar = findViewById(R.id.btn_entrar_inventia);

        btnCrearCuenta.setOnClickListener(v -> {
            Intent intent = new Intent(MainActivity.this, CrearCuentaActivity.class);
            startActivity(intent);
            overridePendingTransition(android.R.anim.fade_in, android.R.anim.fade_out);
            finish();
        });

        btnEntrar.setOnClickListener(v -> {
            String correoIngresado = etCorreo.getText().toString().trim();
            String contrasenaIngresada = etContrasena.getText().toString().trim();

            if (correoIngresado.isEmpty()) {
                etCorreo.setError("Introduce tu correo");
                etCorreo.requestFocus();
                return;
            }

            if (contrasenaIngresada.isEmpty()) {
                etContrasena.setError("Introduce tu contraseña");
                etContrasena.requestFocus();
                return;
            }

            btnEntrar.setEnabled(false);
            iniciarSesion(correoIngresado, contrasenaIngresada);
        });
    }
    private void iniciarSesion(String email, String password) {
        LoginRequest request = new LoginRequest(email, password);

        RetrofitClient.getAuthApiService().login(request).enqueue(new retrofit2.Callback<AuthResponse>() {
            @Override
            public void onResponse(retrofit2.Call<AuthResponse> call, retrofit2.Response<AuthResponse> response) {
                if (response.isSuccessful() && response.body() != null) {
                    AuthResponse user = response.body();

                    android.content.SharedPreferences prefs = getSharedPreferences("inventia_prefs", MODE_PRIVATE);
                    prefs.edit()
                            .putLong("user_id", user.getId() != null ? user.getId() : -1L)
                            .putString("user_nombre", user.getNombre())
                            .putString("user_negocio", user.getNombreNegocio())
                            .putString("user_email", user.getEmail())
                            .apply();

                    android.widget.Toast.makeText(
                            MainActivity.this,
                            user.getMensaje() != null ? user.getMensaje() : "Bienvenido/a",
                            android.widget.Toast.LENGTH_SHORT
                    ).show();
                    // Aquí puedes lanzar tu siguiente Activity principal
                } else if (response.code() == 401) {
                    android.widget.Toast.makeText(
                            MainActivity.this,
                            "Correo o contraseña incorrectos",
                            android.widget.Toast.LENGTH_SHORT
                    ).show();
                } else {
                    android.widget.Toast.makeText(
                            MainActivity.this,
                            "Error al iniciar sesión (código " + response.code() + ")",
                            android.widget.Toast.LENGTH_SHORT
                    ).show();
                }
            }

            @Override
            public void onFailure(retrofit2.Call<AuthResponse> call, Throwable t) {
                android.widget.Toast.makeText(
                        MainActivity.this,
                        "Error de conexión: " + t.getMessage(),
                        android.widget.Toast.LENGTH_LONG
                ).show();
            }
        });
    }
}