package com.example.inventia;

public class RegisterRequest {
    private String nombre;
    private String nombreNegocio;
    private String email;
    private String password;

    public RegisterRequest(String nombre, String nombreNegocio, String email, String password) {
        this.nombre = nombre;
        this.nombreNegocio = nombreNegocio;
        this.email = email;
        this.password = password;
    }
}
