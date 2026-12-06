package com.example.inventia;

import android.content.Intent;
import android.content.SharedPreferences;
import android.os.Bundle;
import android.util.Patterns;
import android.widget.Button;
import android.widget.CheckBox;
import android.widget.EditText;
import android.widget.Toast;

import androidx.appcompat.app.AppCompatActivity;

public class CrearCuentaActivity extends AppCompatActivity {

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        setContentView(R.layout.crear_cuenta);

        Button btnIniciarSesion = findViewById(R.id.btn_iniciar_sesion);
        EditText etNombre = findViewById(R.id.et_nombre);
        EditText etNomNegocio = findViewById(R.id.et_nom_negocio);
        EditText etCorreo = findViewById(R.id.et_correo);
        EditText etContrasena = findViewById(R.id.et_contraseña);
        CheckBox cbTerminos = findViewById(R.id.cb_terminos);
        Button btnCrearMiCuenta = findViewById(R.id.btn_crear_mi_cuenta);

        btnIniciarSesion.setOnClickListener(v -> {
            Intent intent = new Intent(CrearCuentaActivity.this, MainActivity.class);
            startActivity(intent);
            overridePendingTransition(android.R.anim.fade_in, android.R.anim.fade_out);
            finish();
        });

        btnCrearMiCuenta.setOnClickListener(v -> {
            String nombre = etNombre.getText().toString().trim();
            String negocio = etNomNegocio.getText().toString().trim();
            String correo = etCorreo.getText().toString().trim();
            String contrasena = etContrasena.getText().toString().trim();

            if (nombre.isEmpty()) {
                etNombre.setError("Introduce tu nombre completo");
                etNombre.requestFocus();
                return;
            }

            if (negocio.isEmpty()) {
                etNomNegocio.setError("Introduce el nombre de tu negocio");
                etNomNegocio.requestFocus();
                return;
            }

            if (correo.isEmpty()) {
                etCorreo.setError("Introduce un correo electrónico");
                etCorreo.requestFocus();
                return;
            }

            if (!Patterns.EMAIL_ADDRESS.matcher(correo).matches()) {
                etCorreo.setError("Introduce un correo válido");
                etCorreo.requestFocus();
                return;
            }

            if (contrasena.isEmpty()) {
                etContrasena.setError("Introduce una contraseña");
                etContrasena.requestFocus();
                return;
            }

            if (contrasena.length() < 6) {
                etContrasena.setError("La contraseña debe tener al menos 6 caracteres");
                etContrasena.requestFocus();
                return;
            }

            if (!cbTerminos.isChecked()) {
                Toast.makeText(this, "Debes aceptar los Términos de uso y la Política de privacidad", Toast.LENGTH_SHORT).show();
                return;
            }

            btnCrearMiCuenta.setEnabled(false);
            registrarUsuario(nombre, negocio, correo, contrasena);
        });
    }
    private void registrarUsuario(String nombre, String nombreNegocio, String email, String password) {
        RegisterRequest request = new RegisterRequest(nombre, nombreNegocio, email, password);

        RetrofitClient.getAuthApiService().register(request).enqueue(new retrofit2.Callback<AuthResponse>() {
            @Override
            public void onResponse(retrofit2.Call<AuthResponse> call, retrofit2.Response<AuthResponse> response) {
                AuthResponse created = response.body();
                SharedPreferences prefs = getSharedPreferences("InventiaPrefs", MODE_PRIVATE);
                prefs.edit()
                        .putLong("user_id", created.getId() != null ? created.getId() : -1L)
                        .putString("nombre", created.getNombre() != null ? created.getNombre() : nombre)
                        .putString("negocio", created.getNombreNegocio() != null ? created.getNombreNegocio() : nombreNegocio)
                        .putString("correo", created.getEmail() != null ? created.getEmail() : email)
                        .apply();

                Toast.makeText(
                        CrearCuentaActivity.this,
                        "¡Cuenta creada correctamente!",
                        Toast.LENGTH_LONG
                ).show();

                Intent intent = new Intent(CrearCuentaActivity.this, MainActivity.class);
                startActivity(intent);
                overridePendingTransition(android.R.anim.fade_in, android.R.anim.fade_out);
                finish();
            }

            @Override
            public void onFailure(retrofit2.Call<AuthResponse> call, Throwable t) {
                android.widget.Toast.makeText(
                        CrearCuentaActivity.this,
                        "Error de conexión: " + t.getMessage(),
                        android.widget.Toast.LENGTH_LONG
                ).show();
            }
        });
    }
}