package com.example;
public class App {
 public static void main(String[] args) throws Exception {
  com.sun.net.httpserver.HttpServer s = com.sun.net.httpserver.HttpServer.create(new java.net.InetSocketAddress(8080), 0);
  s.createContext("/", e -> { String r="Hello from EKS - Jenkins Success!"; e.sendResponseHeaders(200, r.length()); e.getResponseBody().write(r.getBytes()); e.getResponseBody().close(); });
  s.start(); System.out.println("App Started");
 }
}
