using ApiVentas.Datos;

var builder = WebApplication.CreateBuilder(args);

builder.Services.AddEndpointsApiExplorer();
builder.Services.AddSwaggerGen(c =>
{
    c.SwaggerDoc("v1", new()
    {
        Title       = "API de Ventas — Sucursal Adicional",
        Version     = "v1",
        Description =
            "API REST local de solo lectura que representa una sucursal adicional. " +
            "El ETL (src/EtlServicio) la consume en la fase de extracción para incorporar " +
            "clientes y productos que no están en los archivos CSV.",
    });
});

var app = builder.Build();

app.UseSwagger();
app.UseSwaggerUI(c =>
{
    c.SwaggerEndpoint("/swagger/v1/swagger.json", "API Ventas v1");
    c.DocumentTitle = "API Ventas — Sucursal Adicional";
});

app.MapGet("/api/clientes", () => Results.Ok(ClientesData.Obtener()))
    .WithName("ListarClientes")
    .WithSummary("Lista todos los clientes")
    .WithTags("Clientes")
    .Produces<List<ClienteRespuesta>>(200);

app.MapGet("/api/clientes/{id:int}", (int id) =>
{
    var cliente = ClientesData.Obtener().FirstOrDefault(c => c.ClienteId == id);
    return cliente is not null ? Results.Ok(cliente) : Results.NotFound();
})
    .WithName("ObtenerClientePorId")
    .WithSummary("Cliente por ID")
    .WithTags("Clientes")
    .Produces<ClienteRespuesta>(200)
    .Produces(404);

app.MapGet("/api/productos", () => Results.Ok(ProductosData.Obtener()))
    .WithName("ListarProductos")
    .WithSummary("Lista todos los productos")
    .WithTags("Productos")
    .Produces<List<ProductoRespuesta>>(200);

app.MapGet("/api/productos/{id:int}", (int id) =>
{
    var producto = ProductosData.Obtener().FirstOrDefault(p => p.ProductoId == id);
    return producto is not null ? Results.Ok(producto) : Results.NotFound();
})
    .WithName("ObtenerProductoPorId")
    .WithSummary("Producto por ID")
    .WithTags("Productos")
    .Produces<ProductoRespuesta>(200)
    .Produces(404);

app.MapGet("/api/estado", () =>
{
    var clientes = ClientesData.Obtener();
    var productos = ProductosData.Obtener();
    return Results.Ok(new
    {
        Nombre         = "API de Ventas — Sucursal Adicional",
        Estado         = "OK",
        TotalClientes  = clientes.Count,
        TotalProductos = productos.Count,
        FechaConsulta  = DateTime.UtcNow.ToString("yyyy-MM-dd HH:mm:ss UTC"),
    });
})
    .WithName("ObtenerEstado")
    .WithSummary("Estado de la API")
    .WithTags("Estado")
    .Produces(200);

app.MapGet("/", () => Results.Ok(new
{
    Nombre    = "API de Ventas — Sucursal Adicional",
    Version   = "1.0",
    Swagger   = "http://localhost:5100/swagger",
    Endpoints = new[]
    {
        "GET /api/clientes",
        "GET /api/clientes/{id}",
        "GET /api/productos",
        "GET /api/productos/{id}",
        "GET /api/estado",
    },
}))
    .ExcludeFromDescription();

app.Lifetime.ApplicationStarted.Register(() =>
    Console.WriteLine("Swagger UI: http://localhost:5100/swagger"));

app.Run("http://localhost:5100");
