<template>
  <div>
    <!-- LOGIN -->
    <div v-if="!sesion" class="login-page">
      <div class="login-card">
        <div class="login-brand">
          <div class="brand-icon">🥪</div>
          <p class="brand-tag">Precooperativa escolar</p>
          <h1>Cooperativa Escolar</h1>
          <p class="brand-sub">Kiosco saludable con app de pedidos</p>
        </div>
        <div class="login-form">
          <div class="auth-tabs">
            <button class="pill" :class="{active: modoAuth === 'login'}" @click="cambiarModoAuth('login')">Iniciar sesión</button>
            <button class="pill" :class="{active: modoAuth === 'registro'}" @click="cambiarModoAuth('registro')">Crear cuenta</button>
          </div>

          <template v-if="modoAuth === 'login'">
            <label class="field">
              <span>Correo electrónico *</span>
              <input v-model.trim="authForm.email" type="email" autocomplete="email" placeholder="nombre@escuela.edu.ar">
            </label>
            <label class="field">
              <span>Contraseña *</span>
              <input v-model="authForm.password" type="password" autocomplete="current-password" placeholder="Tu contraseña" @keyup.enter="ingresar">
            </label>
            <p class="form-error" v-if="authError">{{ authError }}</p>
            <button class="btn btn-primary btn-block" @click="ingresar" :disabled="cargando">
              {{ cargando ? 'Ingresando...' : 'Entrar al sistema' }}
            </button>
          </template>

          <template v-else>
            <label class="field">
              <span>Nombre y apellido *</span>
              <input v-model.trim="authForm.nombre" type="text" placeholder="Ej: Joaquín Alodi" maxlength="60">
            </label>
            <label class="field">
              <span>Curso *</span>
              <input v-model.trim="authForm.curso" type="text" placeholder="Ej: 7°2da" maxlength="20">
            </label>
            <label class="field">
              <span>Correo electrónico *</span>
              <input v-model.trim="authForm.email" type="email" autocomplete="email" placeholder="nombre@escuela.edu.ar">
            </label>
            <label class="field">
              <span>Contraseña * (mínimo 6 caracteres)</span>
              <input v-model="authForm.password" type="password" autocomplete="new-password" placeholder="Creá una contraseña">
            </label>
            <p class="form-error" v-if="authError">{{ authError }}</p>
            <button class="btn btn-primary btn-block" @click="registrarse" :disabled="cargando">
              {{ cargando ? 'Creando cuenta...' : 'Registrarme como asociado/a' }}
            </button>
          </template>

          <p class="login-note" v-if="avisoAuth">{{ avisoAuth }}</p>
          <p class="login-note" v-else>Sistema con autenticación real (Supabase Auth). Tu rol se asigna desde el Consejo.</p>
          <p class="form-error" v-if="errorGlobal">{{ errorGlobal }}</p>
        </div>
      </div>
      <div class="login-info">
        <div class="info-pill"><span class="dot dot-green"></span>Gestionado por estudiantes</div>
        <div class="info-pill"><span class="dot dot-amber"></span>Los excedentes se reinvierten</div>
        <div class="info-pill"><span class="dot dot-blue"></span>Pedidos anticipados para el recreo</div>
      </div>
    </div>

    <!-- APP -->
    <div v-else class="app-shell">
      <aside class="sidebar" :class="{open: menuAbierto}">
        <div class="sidebar-brand">
          <div class="brand-icon small">🥪</div>
          <div>
            <strong>Kiosco saludable</strong>
            <span>Cooperativa escolar</span>
          </div>
        </div>
        <nav class="nav">
          <button v-for="item in menuVisible" :key="item.id" class="nav-item" :class="{active: vista === item.id}" @click="navegar(item.id)">
            <span class="nav-icon">{{ item.icono }}</span>
            <span class="nav-label">{{ item.label }}</span>
            <span v-if="item.badge && item.badge()" class="badge">{{ item.badge() }}</span>
          </button>
        </nav>
        <div class="sidebar-foot">
          <div class="session-box">
            <div class="session-avatar">{{ iniciales }}</div>
            <div class="session-meta">
              <strong>{{ sesion.nombre }}</strong>
              <span>{{ rolLabel(sesion.rol) }}</span>
            </div>
          </div>
          <button class="btn btn-ghost btn-block btn-sm" @click="cerrarSesion">Cerrar sesión</button>
        </div>
      </aside>
      <div class="sidebar-overlay" v-if="menuAbierto" @click="menuAbierto=false"></div>

      <div class="main-wrap">
        <header class="topbar">
          <button class="menu-toggle" @click="menuAbierto = !menuAbierto" aria-label="Menú">☰</button>
          <div class="topbar-title">
            <p class="eyebrow">Sistema de gestión</p>
            <h2>{{ tituloVista }}</h2>
          </div>
          <div class="topbar-right">
            <div class="topbar-chip" v-if="sesion.rol === 'asociado'" @click="navegar('carrito')" title="Ver carrito">
              🛒 Carrito <span class="chip-count" v-if="carritoCantidad">{{ carritoCantidad }}</span>
            </div>
            <div class="topbar-date">{{ fechaHoyTexto }}</div>
          </div>
        </header>

        <main class="content">
          <!-- INICIO -->
          <section v-if="vista === 'inicio'" class="view">
            <div class="welcome-banner">
              <div>
                <p class="eyebrow">Bienvenido/a</p>
                <h3>Hola, {{ sesion.nombre }}</h3>
                <p>Este sistema acompaña la gestión del kiosco saludable de la precooperativa: pedidos anticipados, stock, caja y seguimiento del proyecto.</p>
              </div>
              <div class="welcome-stats">
                <div class="mini-stat"><span class="mini-stat-num">{{ productos.length }}</span><span>productos</span></div>
                <div class="mini-stat"><span class="mini-stat-num">{{ pedidos.length }}</span><span>pedidos</span></div>
                <div class="mini-stat"><span class="mini-stat-num">{{ pedidosListosHoy }}</span><span>listos/entreg.</span></div>
              </div>
            </div>

            <div class="cards-grid">
              <button class="action-card" v-if="puede('catalogo')" @click="navegar('catalogo')">
                <span class="action-icon">🍎</span>
                <strong>Ver catálogo</strong>
                <span>Elegí productos saludables y armá tu pedido.</span>
              </button>
              <button class="action-card" v-if="puede('pedidos')" @click="navegar('pedidos')">
                <span class="action-icon">📋</span>
                <strong>Pedidos del día</strong>
                <span>Prepará y entregá los pedidos por recreo.</span>
              </button>
              <button class="action-card" v-if="puede('productos')" @click="navegar('productos')">
                <span class="action-icon">📦</span>
                <strong>Productos y stock</strong>
                <span>Cargá productos, precios y controlá el stock.</span>
              </button>
              <button class="action-card" v-if="puede('caja')" @click="navegar('caja')">
                <span class="action-icon">💰</span>
                <strong>Libro diario</strong>
                <span>Registrá cobros y gastos y consultá el balance.</span>
              </button>
              <button class="action-card" v-if="puede('tablero')" @click="navegar('tablero')">
                <span class="action-icon">📊</span>
                <strong>Tablero de seguimiento</strong>
                <span>Revisá los KPI y los gráficos del proyecto.</span>
              </button>
              <button class="action-card" v-if="puede('novedades')" @click="navegar('novedades')">
                <span class="action-icon">📢</span>
                <strong>Novedades</strong>
                <span>Menú del día y comunicados de la cooperativa.</span>
              </button>
            </div>

            <div class="panel">
              <div class="panel-header">
                <div>
                  <h3>Novedades y menú del día</h3>
                  <p>Comunicaciones de la Comisión de Comunicación.</p>
                </div>
              </div>
              <div class="news-list">
                <article class="news-item" v-for="n in novedadesOrdenadas.slice(0,3)" :key="n.id">
                  <div class="news-date">{{ formatearFecha(n.fecha) }}</div>
                  <div class="news-body">
                    <strong>{{ n.titulo }}</strong>
                    <p>{{ n.texto }}</p>
                    <span class="muted">Por {{ n.autor }}</span>
                  </div>
                </article>
                <p v-if="novedadesOrdenadas.length===0" class="empty-state">No hay novedades publicadas.</p>
              </div>
            </div>
          </section>

          <!-- CATALOGO -->
          <section v-if="vista === 'catalogo'" class="view">
            <div class="view-header">
              <div>
                <p class="eyebrow">Pedido anticipado</p>
                <h3>Catálogo de productos saludables</h3>
                <p>Elegí lo que querés y agregalo al carrito. Retirás en el recreo.</p>
              </div>
              <div class="view-header-actions">
                <div class="search-box">
                  <span class="search-icon">⌕</span>
                  <input v-model="filtroProducto" type="text" placeholder="Buscar producto..." aria-label="Buscar producto">
                </div>
              </div>
            </div>

            <div class="filters-row">
              <button class="pill" :class="{active: filtroCategoria==='todas'}" @click="filtroCategoria='todas'">Todos</button>
              <button class="pill" :class="{active: filtroCategoria===c}" v-for="c in categorias" :key="c" @click="filtroCategoria=c">{{ c }}</button>
              <label class="toggle-inline"><input type="checkbox" v-model="soloDisponibles"> <span>Solo con stock</span></label>
            </div>

            <div class="product-grid">
              <article class="product-card" v-for="p in productosFiltrados" :key="p.id" :class="{'out-stock': p.stock <= 0}">
                <div class="product-top">
                  <div class="product-emoji">{{ p.emoji }}</div>
                  <span class="stock-pill" :class="stockClase(p)">{{ stockTexto(p) }}</span>
                </div>
                <div class="product-body">
                  <p class="product-cat">{{ p.categoria }}</p>
                  <h4>{{ p.nombre }}</h4>
                  <p class="product-desc">{{ p.descripcion }}</p>
                </div>
                <div class="product-foot">
                  <div class="product-price">$ {{ Number(p.precio).toLocaleString('es-AR') }}</div>
                  <button class="btn btn-primary btn-sm" @click="agregarAlCarrito(p)" :disabled="p.stock <= 0 || !puedeOperar('carrito')">
                    {{ p.stock <= 0 ? 'Sin stock' : 'Agregar' }}
                  </button>
                </div>
              </article>
            </div>
            <p v-if="productosFiltrados.length === 0" class="empty-state">No hay productos que coincidan con el filtro.</p>
          </section>

          <!-- CARRITO -->
          <section v-if="vista === 'carrito'" class="view">
            <div class="view-header">
              <div>
                <p class="eyebrow">Tu pedido</p>
                <h3>Carrito y confirmación</h3>
                <p>Revisá tu pedido antes de confirmarlo. Después vas a recibir un código para retirar.</p>
              </div>
              <button class="btn btn-ghost" @click="navegar('catalogo')">← Seguir eligiendo</button>
            </div>

            <div class="two-col">
              <div class="panel">
                <div class="panel-header">
                  <h3>Productos en el carrito</h3>
                  <span class="muted">{{ carritoCantidad }} ítem(s)</span>
                </div>
                <div v-if="carrito.length === 0" class="empty-state">
                  <p>Tu carrito está vacío.</p>
                  <button class="btn btn-primary btn-sm" @click="navegar('catalogo')">Ir al catálogo</button>
                </div>
                <div v-else class="cart-list">
                  <div class="cart-item" v-for="item in carrito" :key="item.productoId">
                    <div class="cart-item-main">
                      <div class="cart-emoji">{{ productoPorId(item.productoId).emoji }}</div>
                      <div>
                        <strong>{{ productoPorId(item.productoId).nombre }}</strong>
                        <p class="muted">$ {{ Number(productoPorId(item.productoId).precio).toLocaleString('es-AR') }} c/u</p>
                      </div>
                    </div>
                    <div class="cart-item-controls">
                      <div class="qty-control">
                        <button class="qty-btn" @click="cambiarCantidad(item.productoId, -1)" aria-label="Quitar uno">−</button>
                        <span class="qty-num">{{ item.cantidad }}</span>
                        <button class="qty-btn" @click="cambiarCantidad(item.productoId, 1)" aria-label="Sumar uno">+</button>
                      </div>
                      <div class="cart-item-total">$ {{ (Number(productoPorId(item.productoId).precio) * item.cantidad).toLocaleString('es-AR') }}</div>
                      <button class="btn-icon" @click="quitarDelCarrito(item.productoId)" title="Quitar">✕</button>
                    </div>
                  </div>
                </div>
              </div>

              <div class="panel">
                <div class="panel-header">
                  <h3>Confirmar pedido</h3>
                </div>
                <div class="confirm-box">
                  <label class="field">
                    <span>Recreo para retirar</span>
                    <select v-model="pedidoForm.recreo">
                      <option value="Primer recreo">Primer recreo (10:00)</option>
                      <option value="Segundo recreo">Segundo recreo (12:10)</option>
                    </select>
                  </label>
                  <label class="field">
                    <span>Nota (opcional)</span>
                    <input v-model="pedidoForm.nota" type="text" placeholder="Ej: sin mayonesa" maxlength="80">
                  </label>
                  <div class="summary">
                    <div class="summary-row"><span>Productos</span><span>{{ carritoCantidad }}</span></div>
                    <div class="summary-row total"><span>Total</span><span>$ {{ carritoTotal.toLocaleString('es-AR') }}</span></div>
                  </div>
                  <p class="form-error" v-if="pedidoError">{{ pedidoError }}</p>
                  <button class="btn btn-primary btn-block" @click="confirmarPedido" :disabled="carrito.length === 0 || !puedeOperar('pedidos') || guardando">
                    {{ guardando ? 'Confirmando...' : 'Confirmar pedido' }}
                  </button>
                  <p class="muted small">Al confirmar se genera un código. Mostralo en el kiosco para retirar.</p>
                </div>
              </div>
            </div>
          </section>

          <!-- CONFIRMACION -->
          <section v-if="vista === 'confirmacion'" class="view">
            <div class="success-card">
              <div class="success-icon">✓</div>
              <p class="eyebrow">Pedido confirmado</p>
              <h3>¡Tu pedido ya está registrado!</h3>
              <p>Mostrá este código en el kiosco para retirar en el recreo.</p>
              <div class="order-code">{{ ultimoPedido ? ultimoPedido.codigo : '—' }}</div>
              <div class="success-details" v-if="ultimoPedido">
                <div class="detail"><span>Recreo</span><strong>{{ ultimoPedido.recreo }}</strong></div>
                <div class="detail"><span>Total</span><strong>$ {{ Number(ultimoPedido.total).toLocaleString('es-AR') }}</strong></div>
                <div class="detail"><span>Estado</span><strong class="status-text pendiente">Pendiente</strong></div>
              </div>
              <div class="success-items" v-if="ultimoPedido">
                <div class="success-item" v-for="it in ultimoPedido.items" :key="it.producto_id">
                  <span>{{ productoPorId(it.producto_id).nombre }} x{{ it.cantidad }}</span>
                  <span>$ {{ (Number(it.precio_unitario) * it.cantidad).toLocaleString('es-AR') }}</span>
                </div>
              </div>
              <div class="success-actions">
                <button class="btn btn-primary" @click="navegar('mis-pedidos')">Ver mis pedidos</button>
                <button class="btn btn-ghost" @click="navegar('catalogo')">Hacer otro pedido</button>
              </div>
            </div>
          </section>
          <!-- MIS PEDIDOS -->
          <section v-if="vista === 'mis-pedidos'" class="view">
            <div class="view-header">
              <div>
                <p class="eyebrow">Historial</p>
                <h3>Mis pedidos</h3>
                <p>Consultá el estado de tus pedidos y cancelá si todavía no se empezó a preparar.</p>
              </div>
            </div>
            <div class="panel">
              <div class="table-wrap" v-if="misPedidos.length">
                <table class="table">
                  <thead>
                    <tr>
                      <th>Código</th>
                      <th>Fecha</th>
                      <th>Recreo</th>
                      <th>Detalle</th>
                      <th>Total</th>
                      <th>Estado</th>
                      <th>Acción</th>
                    </tr>
                  </thead>
                  <tbody>
                    <tr v-for="p in misPedidos" :key="p.id">
                      <td><strong>{{ p.codigo }}</strong></td>
                      <td>{{ formatearFechaHora(p.fecha) }}</td>
                      <td>{{ p.recreo }}</td>
                      <td class="td-detail">{{ resumenItems(p) }}</td>
                      <td>$ {{ Number(p.total).toLocaleString('es-AR') }}</td>
                      <td><span class="status" :class="p.estado">{{ estadoLabel(p.estado) }}</span></td>
                      <td>
                        <button class="btn btn-ghost btn-xs" v-if="p.estado === 'pendiente'" @click="cancelarPedido(p)">Cancelar</button>
                        <span v-else class="muted">—</span>
                      </td>
                    </tr>
                  </tbody>
                </table>
              </div>
              <p v-else class="empty-state">Todavía no hiciste pedidos.</p>
            </div>
          </section>

          <!-- PEDIDOS DEL DIA (CONSEJO) -->
          <section v-if="vista === 'pedidos'" class="view">
            <div class="view-header">
              <div>
                <p class="eyebrow">Operación del recreo</p>
                <h3>Pedidos del día</h3>
                <p>Prepará y entregá los pedidos por orden de llegada. El asociado retira con su código.</p>
              </div>
              <div class="view-header-actions">
                <select v-model="filtroEstadoPedido" class="select-inline">
                  <option value="todos">Todos los estados</option>
                  <option value="pendiente">Pendientes</option>
                  <option value="preparacion">En preparación</option>
                  <option value="listo">Listos</option>
                  <option value="entregado">Entregados</option>
                  <option value="cancelado">Cancelados</option>
                </select>
                <select v-model="filtroRecreo" class="select-inline">
                  <option value="todos">Todos los recreos</option>
                  <option value="Primer recreo">Primer recreo</option>
                  <option value="Segundo recreo">Segundo recreo</option>
                </select>
              </div>
            </div>

            <div class="stats-row">
              <div class="stat-card"><span class="stat-label">Pendientes</span><strong class="stat-value amber">{{ contarPedidos('pendiente') }}</strong></div>
              <div class="stat-card"><span class="stat-label">En preparación</span><strong class="stat-value blue">{{ contarPedidos('preparacion') }}</strong></div>
              <div class="stat-card"><span class="stat-label">Listos</span><strong class="stat-value green">{{ contarPedidos('listo') }}</strong></div>
              <div class="stat-card"><span class="stat-label">Entregados</span><strong class="stat-value">{{ contarPedidos('entregado') }}</strong></div>
            </div>

            <div class="panel">
              <div class="table-wrap">
                <table class="table">
                  <thead>
                    <tr>
                      <th>Código</th>
                      <th>Asociado/a</th>
                      <th>Recreo</th>
                      <th>Detalle</th>
                      <th>Total</th>
                      <th>Estado</th>
                      <th>Cambiar estado</th>
                    </tr>
                  </thead>
                  <tbody>
                    <tr v-for="p in pedidosFiltrados" :key="p.id">
                      <td><strong>{{ p.codigo }}</strong></td>
                      <td>{{ nombreAsociado(p.asociado_id) }}</td>
                      <td>{{ p.recreo }}</td>
                      <td class="td-detail">{{ resumenItems(p) }}</td>
                      <td>$ {{ Number(p.total).toLocaleString('es-AR') }}</td>
                      <td><span class="status" :class="p.estado">{{ estadoLabel(p.estado) }}</span></td>
                      <td>
                        <div class="row-actions" v-if="puedeOperar('pedidos')">
                          <button class="btn btn-xs btn-ghost" v-if="p.estado==='pendiente'" @click="cambiarEstadoPedido(p,'preparacion')">Preparar</button>
                          <button class="btn btn-xs btn-soft" v-if="p.estado==='preparacion'" @click="cambiarEstadoPedido(p,'listo')">Marcar listo</button>
                          <button class="btn btn-xs btn-primary" v-if="p.estado==='listo'" @click="cambiarEstadoPedido(p,'entregado')">Entregado</button>
                          <span v-if="p.estado==='entregado' || p.estado==='cancelado'" class="muted">—</span>
                        </div>
                        <span v-else class="muted">Solo consulta</span>
                      </td>
                    </tr>
                    <tr v-if="pedidosFiltrados.length === 0">
                      <td colspan="7" class="empty-cell">No hay pedidos para mostrar.</td>
                    </tr>
                  </tbody>
                </table>
              </div>
            </div>
          </section>

          <!-- PRODUCTOS / STOCK -->
          <section v-if="vista === 'productos'" class="view">
            <div class="view-header">
              <div>
                <p class="eyebrow">Administración</p>
                <h3>Productos y stock</h3>
                <p>Cargá productos, precios y stock. El sistema avisa cuando un producto queda bajo el mínimo.</p>
              </div>
              <button class="btn btn-primary" v-if="puedeOperar('productos')" @click="abrirFormProducto()">+ Nuevo producto</button>
            </div>

            <div class="alert alert-warn" v-if="productosBajoStock.length">
              <strong>Stock bajo:</strong>
              <span v-for="(p, i) in productosBajoStock" :key="p.id">{{ p.nombre }} ({{ p.stock }}/mín. {{ p.stock_minimo }}){{ i < productosBajoStock.length-1 ? ', ' : '' }}</span>
            </div>

            <div class="panel" v-if="mostrarFormProducto">
              <div class="panel-header">
                <h3>{{ productoForm.id ? 'Editar producto' : 'Nuevo producto' }}</h3>
                <button class="btn btn-ghost btn-sm" @click="cerrarFormProducto">Cerrar</button>
              </div>
              <form class="form-grid" @submit.prevent="guardarProducto">
                <label class="field">
                  <span>Nombre *</span>
                  <input v-model.trim="productoForm.nombre" type="text" required maxlength="50" placeholder="Ej: Sándwich de pollo">
                </label>
                <label class="field">
                  <span>Categoría *</span>
                  <select v-model="productoForm.categoria" required>
                    <option value="Frutas">Frutas</option>
                    <option value="Sándwiches">Sándwiches</option>
                    <option value="Bebidas">Bebidas</option>
                    <option value="Snacks">Snacks</option>
                  </select>
                </label>
                <label class="field">
                  <span>Precio ($) *</span>
                  <input v-model.number="productoForm.precio" type="number" min="1" max="99999" required>
                </label>
                <label class="field">
                  <span>Stock *</span>
                  <input v-model.number="productoForm.stock" type="number" min="0" max="9999" required>
                </label>
                <label class="field">
                  <span>Stock mínimo *</span>
                  <input v-model.number="productoForm.stock_minimo" type="number" min="0" max="9999" required>
                </label>
                <label class="field">
                  <span>Emoji</span>
                  <input v-model="productoForm.emoji" type="text" maxlength="4" placeholder="🍎">
                </label>
                <label class="field field-full">
                  <span>Descripción</span>
                  <input v-model.trim="productoForm.descripcion" type="text" maxlength="100" placeholder="Descripción breve">
                </label>
                <div class="field field-full form-actions">
                  <p class="form-error" v-if="productoError">{{ productoError }}</p>
                  <button type="submit" class="btn btn-primary" :disabled="guardando">{{ guardando ? 'Guardando...' : 'Guardar producto' }}</button>
                  <button type="button" class="btn btn-ghost" @click="cerrarFormProducto">Cancelar</button>
                </div>
              </form>
            </div>

            <div class="panel">
              <div class="panel-header">
                <h3>Listado de productos</h3>
                <div class="search-box small">
                  <span class="search-icon">⌕</span>
                  <input v-model="filtroProductoAdmin" type="text" placeholder="Buscar..." aria-label="Buscar producto">
                </div>
              </div>
              <div class="table-wrap">
                <table class="table">
                  <thead>
                    <tr><th>Producto</th><th>Categoría</th><th>Precio</th><th>Stock</th><th>Mínimo</th><th>Estado</th><th>Acciones</th></tr>
                  </thead>
                  <tbody>
                    <tr v-for="p in productosAdminFiltrados" :key="p.id">
                      <td><span class="table-emoji">{{ p.emoji }}</span> <strong>{{ p.nombre }}</strong></td>
                      <td>{{ p.categoria }}</td>
                      <td>$ {{ Number(p.precio).toLocaleString('es-AR') }}</td>
                      <td>{{ p.stock }}</td>
                      <td>{{ p.stock_minimo }}</td>
                      <td><span class="stock-pill" :class="stockClase(p)">{{ stockTexto(p) }}</span></td>
                      <td>
                        <div class="row-actions" v-if="puedeOperar('productos')">
                          <button class="btn btn-xs btn-ghost" @click="abrirFormProducto(p)">Editar</button>
                          <button class="btn btn-xs btn-danger-ghost" @click="eliminarProducto(p)">Eliminar</button>
                        </div>
                        <span v-else class="muted">Solo consulta</span>
                      </td>
                    </tr>
                  </tbody>
                </table>
              </div>
            </div>
          </section>
          <!-- CAJA / LIBRO DIARIO -->
          <section v-if="vista === 'caja'" class="view">
            <div class="view-header">
              <div>
                <p class="eyebrow">Tesorería</p>
                <h3>Libro diario y balance</h3>
                <p>Registrá cobros y gastos. Los movimientos quedan guardados con fecha y responsable.</p>
              </div>
              <button class="btn btn-primary" v-if="puedeOperar('caja')" @click="mostrarFormMovimiento = !mostrarFormMovimiento">{{ mostrarFormMovimiento ? 'Cerrar' : '+ Registrar movimiento' }}</button>
            </div>

            <div class="stats-row">
              <div class="stat-card"><span class="stat-label">Ingresos</span><strong class="stat-value green">$ {{ totalIngresos.toLocaleString('es-AR') }}</strong></div>
              <div class="stat-card"><span class="stat-label">Gastos</span><strong class="stat-value red">$ {{ totalGastos.toLocaleString('es-AR') }}</strong></div>
              <div class="stat-card"><span class="stat-label">Saldo / excedente</span><strong class="stat-value" :class="saldo >= 0 ? 'green' : 'red'">$ {{ saldo.toLocaleString('es-AR') }}</strong></div>
              <div class="stat-card"><span class="stat-label">Margen sobre ventas</span><strong class="stat-value" :class="margen >= 10 ? 'green' : 'amber'">{{ margen.toFixed(1) }}%</strong></div>
            </div>

            <div class="panel" v-if="mostrarFormMovimiento">
              <div class="panel-header"><h3>Nuevo movimiento</h3></div>
              <form class="form-grid" @submit.prevent="guardarMovimiento">
                <label class="field">
                  <span>Tipo *</span>
                  <select v-model="movForm.tipo" required>
                    <option value="ingreso">Ingreso (cobro)</option>
                    <option value="gasto">Gasto</option>
                  </select>
                </label>
                <label class="field">
                  <span>Concepto *</span>
                  <input v-model.trim="movForm.concepto" type="text" required maxlength="80" placeholder="Ej: Venta del recreo / Compra de frutas">
                </label>
                <label class="field">
                  <span>Monto ($) *</span>
                  <input v-model.number="movForm.monto" type="number" min="1" required>
                </label>
                <label class="field">
                  <span>Fecha *</span>
                  <input v-model="movForm.fecha" type="date" required>
                </label>
                <div class="field field-full form-actions">
                  <p class="form-error" v-if="movError">{{ movError }}</p>
                  <button type="submit" class="btn btn-primary" :disabled="guardando">{{ guardando ? 'Guardando...' : 'Guardar movimiento' }}</button>
                </div>
              </form>
            </div>

            <div class="panel">
              <div class="panel-header">
                <h3>Movimientos</h3>
                <div class="filters-row compact">
                  <select v-model="filtroMovimiento" class="select-inline">
                    <option value="todos">Todos</option>
                    <option value="ingreso">Ingresos</option>
                    <option value="gasto">Gastos</option>
                  </select>
                </div>
              </div>
              <div class="table-wrap">
                <table class="table">
                  <thead><tr><th>Fecha</th><th>Tipo</th><th>Concepto</th><th>Responsable</th><th>Monto</th></tr></thead>
                  <tbody>
                    <tr v-for="m in movimientosFiltrados" :key="m.id">
                      <td>{{ formatearFecha(m.fecha) }}</td>
                      <td><span class="status" :class="m.tipo === 'ingreso' ? 'entregado' : 'cancelado'">{{ m.tipo === 'ingreso' ? 'Ingreso' : 'Gasto' }}</span></td>
                      <td>{{ m.concepto }}</td>
                      <td>{{ m.responsable }}</td>
                      <td :class="m.tipo === 'ingreso' ? 'amount-pos' : 'amount-neg'">{{ m.tipo === 'ingreso' ? '+' : '-' }} $ {{ Number(m.monto).toLocaleString('es-AR') }}</td>
                    </tr>
                    <tr v-if="movimientosFiltrados.length===0"><td colspan="5" class="empty-cell">No hay movimientos registrados.</td></tr>
                  </tbody>
                </table>
              </div>
            </div>
          </section>

          <!-- NOVEDADES -->
          <section v-if="vista === 'novedades'" class="view">
            <div class="view-header">
              <div>
                <p class="eyebrow">Comunicación</p>
                <h3>Novedades y menú del día</h3>
                <p>Informaciones y menú saludable publicados para la comunidad escolar.</p>
              </div>
              <button class="btn btn-primary" v-if="puedeOperar('novedades')" @click="mostrarFormNovedad = !mostrarFormNovedad">{{ mostrarFormNovedad ? 'Cerrar' : '+ Publicar novedad' }}</button>
            </div>

            <div class="panel" v-if="mostrarFormNovedad">
              <div class="panel-header"><h3>Nueva novedad</h3></div>
              <form class="form-grid" @submit.prevent="guardarNovedad">
                <label class="field field-full">
                  <span>Título *</span>
                  <input v-model.trim="novedadForm.titulo" type="text" required maxlength="80" placeholder="Ej: Menú saludable del martes">
                </label>
                <label class="field field-full">
                  <span>Mensaje *</span>
                  <textarea v-model.trim="novedadForm.texto" rows="3" required maxlength="280" placeholder="Escribí la novedad..."></textarea>
                </label>
                <div class="field field-full form-actions">
                  <p class="form-error" v-if="novedadError">{{ novedadError }}</p>
                  <button type="submit" class="btn btn-primary" :disabled="guardando">{{ guardando ? 'Publicando...' : 'Publicar' }}</button>
                </div>
              </form>
            </div>

            <div class="news-list">
              <article class="news-item panel" v-for="n in novedadesOrdenadas" :key="n.id">
                <div class="news-date">{{ formatearFecha(n.fecha) }}</div>
                <div class="news-body">
                  <strong>{{ n.titulo }}</strong>
                  <p>{{ n.texto }}</p>
                  <span class="muted">Por {{ n.autor }}</span>
                </div>
                <button class="btn-icon" v-if="puedeOperar('novedades')" @click="eliminarNovedad(n)" title="Eliminar">✕</button>
              </article>
            </div>
          </section>

          <!-- ASOCIADOS -->
          <section v-if="vista === 'asociados'" class="view">
            <div class="view-header">
              <div>
                <p class="eyebrow">Consejo / Secretaría</p>
                <h3>Asociados</h3>
                <p>Registro de estudiantes asociados a la precooperativa.</p>
              </div>
              <button class="btn btn-primary" v-if="puedeOperar('asociados')" @click="abrirFormAsociado()">+ Nuevo asociado</button>
            </div>

            <div class="panel" v-if="mostrarFormAsociado">
              <div class="panel-header"><h3>{{ asociadoForm.id ? 'Editar asociado' : 'Nuevo asociado' }}</h3></div>
              <form class="form-grid" @submit.prevent="guardarAsociado">
                <label class="field"><span>Nombre y apellido *</span><input v-model.trim="asociadoForm.nombre" required maxlength="60"></label>
                <label class="field"><span>Curso *</span><input v-model.trim="asociadoForm.curso" required maxlength="20" placeholder="Ej: 7°2da"></label>
                <label class="field">
                  <span>Estado</span>
                  <select v-model="asociadoForm.estado">
                    <option value="activo">Activo</option>
                    <option value="inactivo">Inactivo</option>
                  </select>
                </label>
                <div class="field form-actions align-end">
                  <p class="form-error" v-if="asociadoError">{{ asociadoError }}</p>
                  <button type="submit" class="btn btn-primary" :disabled="guardando">{{ guardando ? 'Guardando...' : 'Guardar' }}</button>
                  <button type="button" class="btn btn-ghost" @click="mostrarFormAsociado=false">Cancelar</button>
                </div>
              </form>
            </div>

            <div class="panel">
              <div class="table-wrap">
                <table class="table">
                  <thead><tr><th>Nombre</th><th>Curso</th><th>Alta</th><th>Estado</th><th>Acciones</th></tr></thead>
                  <tbody>
                    <tr v-for="a in asociados" :key="a.id">
                      <td><strong>{{ a.nombre }}</strong></td>
                      <td>{{ a.curso }}</td>
                      <td>{{ formatearFecha(a.fecha_alta) }}</td>
                      <td><span class="status" :class="a.estado === 'activo' ? 'entregado' : 'cancelado'">{{ a.estado }}</span></td>
                      <td>
                        <div class="row-actions" v-if="puedeOperar('asociados')">
                          <button class="btn btn-xs btn-ghost" @click="abrirFormAsociado(a)">Editar</button>
                        </div>
                        <span v-else class="muted">Solo consulta</span>
                      </td>
                    </tr>
                  </tbody>
                </table>
              </div>
            </div>
          </section>

          <!-- ACTAS -->
          <section v-if="vista === 'actas'" class="view">
            <div class="view-header">
              <div>
                <p class="eyebrow">Transparencia</p>
                <h3>Actas y acuerdos</h3>
                <p>Registro de decisiones de la Asamblea y del Consejo. Todos los asociados pueden consultarlas.</p>
              </div>
              <button class="btn btn-primary" v-if="puedeOperar('actas')" @click="mostrarFormActa = !mostrarFormActa">{{ mostrarFormActa ? 'Cerrar' : '+ Nueva acta' }}</button>
            </div>

            <div class="panel" v-if="mostrarFormActa">
              <div class="panel-header"><h3>Registrar acta</h3></div>
              <form class="form-grid" @submit.prevent="guardarActa">
                <label class="field"><span>Fecha *</span><input v-model="actaForm.fecha" type="date" required></label>
                <label class="field"><span>Tipo *</span>
                  <select v-model="actaForm.tipo"><option>Asamblea</option><option>Consejo</option><option>Comisión</option></select>
                </label>
                <label class="field field-full"><span>Tema / decisiones *</span><textarea v-model.trim="actaForm.tema" rows="3" required maxlength="300" placeholder="Qué se trató y qué se decidió"></textarea></label>
                <label class="field field-full"><span>Asistentes / firmas *</span><input v-model.trim="actaForm.asistentes" required maxlength="160" placeholder="Nombres de los presentes"></label>
                <div class="field field-full form-actions">
                  <p class="form-error" v-if="actaError">{{ actaError }}</p>
                  <button type="submit" class="btn btn-primary" :disabled="guardando">{{ guardando ? 'Guardando...' : 'Guardar acta' }}</button>
                </div>
              </form>
            </div>

            <div class="panel">
              <div class="table-wrap">
                <table class="table">
                  <thead><tr><th>Fecha</th><th>Tipo</th><th>Tema / decisiones</th><th>Asistentes</th></tr></thead>
                  <tbody>
                    <tr v-for="a in actasOrdenadas" :key="a.id">
                      <td>{{ formatearFecha(a.fecha) }}</td>
                      <td><span class="status listo">{{ a.tipo }}</span></td>
                      <td>{{ a.tema }}</td>
                      <td>{{ a.asistentes }}</td>
                    </tr>
                  </tbody>
                </table>
              </div>
            </div>
          </section>
          <!-- TABLERO / KPI -->
          <section v-if="vista === 'tablero'" class="view">
            <div class="view-header">
              <div>
                <p class="eyebrow">Seguimiento del proyecto</p>
                <h3>Tablero de control</h3>
                <p>Indicadores del primer trimestre. Permiten evaluar si la precooperativa cumple sus objetivos.</p>
              </div>
              <div class="period-chip">Período: marzo-mayo (1er trimestre) · Datos en Supabase</div>
            </div>

            <div class="kpi-grid">
              <div class="kpi-card" v-for="k in kpis" :key="k.id">
                <div class="kpi-head">
                  <span class="kpi-cat">{{ k.categoria }}</span>
                  <span class="status" :class="k.semaforo">{{ k.semaforo === 'entregado' ? 'En meta' : (k.semaforo === 'preparacion' ? 'Cerca' : 'Bajo meta') }}</span>
                </div>
                <div class="kpi-value">{{ k.valorActual }}<span class="kpi-unit">{{ k.unidad }}</span></div>
                <h4 class="kpi-name">{{ k.nombre }}</h4>
                <div class="kpi-meta">
                  <span>Meta: <strong>{{ k.meta }}{{ k.unidad }}</strong></span>
                  <span>{{ k.frecuencia }}</span>
                </div>
                <div class="kpi-bar"><div class="kpi-bar-fill" :class="k.semaforo" :style="{width: Math.min(k.valorActual / k.meta * 100, 100) + '%'}"></div></div>
                <p class="kpi-responsable">Responsable: {{ k.responsable }}</p>
              </div>
            </div>

            <div class="charts-grid">
              <div class="panel chart-panel">
                <div class="panel-header">
                  <div>
                    <h3>Pedidos por semana</h3>
                    <p>Volumen de uso de la app (métrica de proceso).</p>
                  </div>
                </div>
                <div class="chart-box"><canvas ref="chartPedidos"></canvas></div>
                <p class="chart-note">Los pedidos crecen semana a semana. El pico coincide con la difusión del menú del día.</p>
              </div>
              <div class="panel chart-panel">
                <div class="panel-header">
                  <div>
                    <h3>Productos más vendidos</h3>
                    <p>Preferencias para ajustar el surtido (KPI de comunidad).</p>
                  </div>
                </div>
                <div class="chart-box"><canvas ref="chartProductos"></canvas></div>
                <p class="chart-note">Los sándwiches y los jugos lideran. Las frutas mantienen una salida estable.</p>
              </div>
            </div>

            <div class="panel chart-panel">
              <div class="panel-header">
                <div>
                  <h3>Ingresos vs. gastos por mes</h3>
                  <p>Base del margen de excedente (KPI financiero).</p>
                </div>
              </div>
              <div class="chart-box chart-box-wide"><canvas ref="chartBalance"></canvas></div>
              <p class="chart-note">En los tres meses hubo excedente. El margen acumulado del trimestre es {{ margen.toFixed(1) }}%, por encima de la meta del 10%.</p>
            </div>

            <div class="panel">
              <div class="panel-header">
                <div>
                  <h3>Resumen de seguimiento</h3>
                  <p>Lectura rápida para la asamblea.</p>
                </div>
              </div>
              <div class="summary-grid">
                <div class="summary-block">
                  <h4>Lo que va bien</h4>
                  <ul class="check-list">
                    <li>El margen de excedente ({{ margen.toFixed(1) }}%) supera la meta del 10%.</li>
                    <li>La satisfacción llegó al 84% (meta 80%).</li>
                    <li>Los pedidos a tiempo mejoraron hasta 91%.</li>
                  </ul>
                </div>
                <div class="summary-block">
                  <h4>A mejorar</h4>
                  <ul class="check-list warn">
                    <li>Las tareas en término están en 75%: falta cumplir la meta del 80%.</li>
                    <li>Algunos productos quedan con stock bajo cerca del recreo.</li>
                    <li>Hay que registrar todas las tareas en actas para medir mejor.</li>
                  </ul>
                </div>
                <div class="summary-block">
                  <h4>Próximas acciones</h4>
                  <ul class="check-list info">
                    <li>Revisar la carga de tareas por comisión en la próxima reunión.</li>
                    <li>Definir reposición mínima semanal para frutas y bebidas.</li>
                    <li>Repetir la encuesta breve al cierre de cada mes.</li>
                  </ul>
                </div>
              </div>
            </div>
          </section>

          <!-- AYUDA / SOBRE -->
          <section v-if="vista === 'ayuda'" class="view">
            <div class="view-header">
              <div>
                <p class="eyebrow">Información</p>
                <h3>Sobre este sistema</h3>
                <p>Proyecto Vite + Vue conectado a Supabase (Etapa 6).</p>
              </div>
            </div>
            <div class="panel">
              <div class="about-grid">
                <div class="about-block">
                  <h4>Qué es</h4>
                  <p>Sistema web para gestionar el kiosco saludable de la Cooperativa Escolar: catálogo, pedidos anticipados, stock, caja, novedades, asociados, actas y tablero de KPI.</p>
                </div>
                <div class="about-block">
                  <h4>Tecnología</h4>
                  <p><strong>Vue.js 3 + Vite</strong> en el frontend. <strong>Supabase</strong> (PostgreSQL, API REST y RLS) como base de datos en la nube. La confirmación de pedidos usa una función SQL que descuenta stock de forma atómica.</p>
                </div>
                <div class="about-block">
                  <h4>Roles</h4>
                  <p>Asociado/a, Consejo, Comisiones (Administración, Comunicación, Técnica), Tesorería, Sindicatura y Docentes guía. Cada rol ve y puede hacer solo lo que le corresponde.</p>
                </div>
                <div class="about-block">
                  <h4>Seguridad</h4>
                  <p>Autenticación real con <strong>Supabase Auth</strong>, perfiles con roles y políticas <strong>RLS</strong> en PostgreSQL. Cada usuario solo ve y modifica lo que su rol permite.</p>
                </div>
              </div>
            </div>
          </section>

          <!-- USUARIOS Y ROLES (CONSEJO) -->
          <section v-if="vista === 'usuarios'" class="view">
            <div class="view-header">
              <div>
                <p class="eyebrow">Consejo de Administración</p>
                <h3>Usuarios y roles</h3>
                <p>Cada cuenta registrada tiene un perfil con un rol según el reglamento. Solo el Consejo puede cambiarlos.</p>
              </div>
              <button class="btn btn-ghost btn-sm" @click="cargarPerfiles">Actualizar</button>
            </div>

            <div class="panel">
              <div class="table-wrap">
                <table class="table">
                  <thead><tr><th>Usuario</th><th>Correo</th><th>Asociado vinculado</th><th>Rol</th><th>Cambiar rol</th></tr></thead>
                  <tbody>
                    <tr v-for="per in perfilesOrdenados" :key="per.id">
                      <td><strong>{{ per.nombre || 'Sin nombre' }}</strong></td>
                      <td>{{ per.email }}</td>
                      <td>{{ nombreAsociado(per.asociado_id) }}</td>
                      <td><span class="status listo">{{ rolLabel(per.rol) }}</span></td>
                      <td>
                        <select class="select-inline" :value="per.rol" @change="cambiarRolPerfil(per, $event.target.value)" :disabled="guardando">
                          <option v-for="r in rolesDisponibles" :key="r.value" :value="r.value">{{ r.label }}</option>
                        </select>
                      </td>
                    </tr>
                    <tr v-if="perfilesOrdenados.length===0"><td colspan="5" class="empty-cell">No hay perfiles registrados.</td></tr>
                  </tbody>
                </table>
              </div>
            </div>
          </section>
        </main>

        <footer class="footer">
          <span>Cooperativa Escolar - Kiosco saludable con app de pedidos</span>
          <span>Etapa 6 · Vite + Vue + Supabase</span>
        </footer>
      </div>
    </div>

    <!-- TOAST -->
    <div class="toast-wrap" aria-live="polite">
      <div v-for="t in toasts" :key="t.id" class="toast" :class="t.tipo">{{ t.msg }}</div>
    </div>

    <!-- CONFIRM MODAL -->
    <div class="modal-overlay" v-if="confirmacion.mostrar" @click.self="resolverConfirm(false)">
      <div class="modal">
        <h4>{{ confirmacion.titulo }}</h4>
        <p>{{ confirmacion.mensaje }}</p>
        <div class="modal-actions">
          <button class="btn btn-ghost" @click="resolverConfirm(false)">Cancelar</button>
          <button class="btn" :class="confirmacion.peligro ? 'btn-danger' : 'btn-primary'" @click="resolverConfirm(true)">{{ confirmacion.aceptar }}</button>
        </div>
      </div>
    </div>
  </div>
</template>
<script>
import { supabase } from './supabase'
import Chart from 'chart.js/auto'

const hoyISO = () => {
  const d = new Date()
  const pad = (n) => String(n).padStart(2, '0')
  return `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}`
}
const uid = (p) => p + '-' + Math.random().toString(36).slice(2, 8) + Date.now().toString(36).slice(-4)

export default {
  name: 'App',
  data() {
    return {
      cargando: false,
      guardando: false,
      errorGlobal: '',
      modoAuth: 'login',
      authForm: { email: '', password: '', nombre: '', curso: '' },
      authError: '',
      avisoAuth: '',
      sesion: null,
      perfil: null,
      perfiles: [],
      authListener: null,
      vista: 'inicio',
      menuAbierto: false,
      // datos
      asociados: [],
      productos: [],
      pedidos: [],
      movimientos: [],
      novedades: [],
      actas: [],
      // ui
      filtroProducto: '',
      filtroCategoria: 'todas',
      soloDisponibles: false,
      filtroProductoAdmin: '',
      filtroEstadoPedido: 'todos',
      filtroRecreo: 'todos',
      filtroMovimiento: 'todos',
      carrito: [],
      pedidoForm: { recreo: 'Primer recreo', nota: '' },
      pedidoError: '',
      ultimoPedido: null,
      mostrarFormProducto: false,
      productoForm: this.productoVacio(),
      productoError: '',
      mostrarFormMovimiento: false,
      movForm: { tipo: 'ingreso', concepto: '', monto: '', fecha: hoyISO() },
      movError: '',
      mostrarFormNovedad: false,
      novedadForm: { titulo: '', texto: '' },
      novedadError: '',
      mostrarFormAsociado: false,
      asociadoForm: { id: null, nombre: '', curso: '', estado: 'activo', fecha_alta: hoyISO() },
      asociadoError: '',
      mostrarFormActa: false,
      actaForm: { fecha: hoyISO(), tipo: 'Asamblea', tema: '', asistentes: '' },
      actaError: '',
      toasts: [],
      confirmacion: { mostrar: false, titulo: '', mensaje: '', aceptar: 'Aceptar', peligro: false, resolver: null },
      charts: {}
    }
  },
  computed: {
    fechaHoyTexto() {
      return new Date().toLocaleDateString('es-AR', { weekday: 'long', year: 'numeric', month: 'long', day: 'numeric' })
    },
    iniciales() {
      if (!this.sesion) return '?'
      return this.sesion.nombre.split(' ').filter(Boolean).slice(0, 2).map(p => p[0].toUpperCase()).join('')
    },
    asociadosActivos() { return this.asociados.filter(a => a.estado === 'activo') },
    categorias() { return [...new Set(this.productos.map(p => p.categoria))] },
    productosFiltrados() {
      const q = this.filtroProducto.toLowerCase().trim()
      return this.productos.filter(p => {
        const okQ = !q || p.nombre.toLowerCase().includes(q) || p.categoria.toLowerCase().includes(q)
        const okC = this.filtroCategoria === 'todas' || p.categoria === this.filtroCategoria
        const okS = !this.soloDisponibles || p.stock > 0
        return okQ && okC && okS
      })
    },
    productosAdminFiltrados() {
      const q = this.filtroProductoAdmin.toLowerCase().trim()
      return this.productos.filter(p => !q || p.nombre.toLowerCase().includes(q) || p.categoria.toLowerCase().includes(q))
    },
    productosBajoStock() { return this.productos.filter(p => p.stock <= p.stock_minimo) },
    carritoCantidad() { return this.carrito.reduce((a, i) => a + i.cantidad, 0) },
    carritoTotal() { return this.carrito.reduce((a, i) => a + (Number(this.productoPorId(i.productoId).precio) * i.cantidad), 0) },
    pedidosListosHoy() { return this.pedidos.filter(p => p.estado === 'listo' || p.estado === 'entregado').length },
    pedidosFiltrados() {
      return this.pedidos
        .filter(p => this.filtroEstadoPedido === 'todos' || p.estado === this.filtroEstadoPedido)
        .filter(p => this.filtroRecreo === 'todos' || p.recreo === this.filtroRecreo)
        .slice().sort((a, b) => new Date(a.fecha) - new Date(b.fecha))
    },
    misPedidos() {
      if (!this.sesion || !this.perfil) return []
      // staff también puede ver "mis pedidos" si tiene asociado vinculado
      return this.pedidos.filter(p => p.asociado_id === this.perfil.asociado_id).slice().sort((a, b) => new Date(b.fecha) - new Date(a.fecha))
    },
    perfilesOrdenados() { return this.perfiles.slice().sort((a, b) => String(a.nombre || a.email).localeCompare(String(b.nombre || b.email))) },
    rolesDisponibles() {
      return [
        { value: 'asociado', label: 'Asociado/a' },
        { value: 'consejo', label: 'Consejo de Administración' },
        { value: 'administracion', label: 'Comisión de Administración' },
        { value: 'tesoreria', label: 'Tesorería' },
        { value: 'comunicacion', label: 'Comisión de Comunicación' },
        { value: 'tecnica', label: 'Comisión Técnica' },
        { value: 'sindicatura', label: 'Sindicatura' },
        { value: 'docente', label: 'Docente guía / Directivo' },
      ]
    },
    novedadesOrdenadas() { return this.novedades.slice().sort((a, b) => String(b.fecha).localeCompare(String(a.fecha))) },
    actasOrdenadas() { return this.actas.slice().sort((a, b) => String(b.fecha).localeCompare(String(a.fecha))) },
    movimientosFiltrados() {
      const list = this.movimientos.slice().sort((a, b) => String(b.fecha).localeCompare(String(a.fecha)))
      return this.filtroMovimiento === 'todos' ? list : list.filter(m => m.tipo === this.filtroMovimiento)
    },
    totalIngresos() { return this.movimientos.filter(m => m.tipo === 'ingreso').reduce((a, m) => a + Number(m.monto), 0) },
    totalGastos() { return this.movimientos.filter(m => m.tipo === 'gasto').reduce((a, m) => a + Number(m.monto), 0) },
    saldo() { return this.totalIngresos - this.totalGastos },
    margen() {
      if (this.totalIngresos === 0) return 0
      return ((this.totalIngresos - this.totalGastos) / this.totalIngresos) * 100
    },
    kpis() {
      return [
        { id: 'k1', categoria: 'Financiero', nombre: 'Margen de excedente sobre ventas', valorActual: Number(this.margen.toFixed(1)), unidad: '%', meta: 10, frecuencia: 'Mensual', responsable: 'Tesorería', semaforo: this.margen >= 10 ? 'entregado' : (this.margen >= 7 ? 'preparacion' : 'cancelado') },
        { id: 'k2', categoria: 'Usuarios / comunidad', nombre: 'Satisfacción con opciones saludables', valorActual: 84, unidad: '%', meta: 80, frecuencia: 'Mensual', responsable: 'Com. Comunicación', semaforo: 'entregado' },
        { id: 'k3', categoria: 'Procesos', nombre: 'Pedidos entregados a tiempo', valorActual: 91, unidad: '%', meta: 90, frecuencia: 'Semanal', responsable: 'Com. Técnica / Adm.', semaforo: 'entregado' },
        { id: 'k4', categoria: 'Personas', nombre: 'Tareas cumplidas en término', valorActual: 75, unidad: '%', meta: 80, frecuencia: 'Mensual', responsable: 'Secretaría', semaforo: 'preparacion' },
      ]
    },
    tituloVista() {
      const map = {
        inicio: 'Inicio', catalogo: 'Catálogo', carrito: 'Carrito', confirmacion: 'Pedido confirmado',
        'mis-pedidos': 'Mis pedidos', pedidos: 'Pedidos del día', productos: 'Productos y stock',
        caja: 'Libro diario y balance', novedades: 'Novedades', asociados: 'Asociados', actas: 'Actas y acuerdos',
        tablero: 'Tablero de control', ayuda: 'Sobre el sistema', usuarios: 'Usuarios y roles'
      }
      return map[this.vista] || 'Sistema'
    },
    menuVisible() {
      const items = [
        { id: 'inicio', label: 'Inicio', icono: '⌂', roles: ['asociado','consejo','administracion','tesoreria','comunicacion','tecnica','sindicatura','docente'] },
        { id: 'catalogo', label: 'Catálogo', icono: '🍎', roles: ['asociado','consejo','administracion','sindicatura','docente','comunicacion','tesoreria','tecnica'] },
        { id: 'carrito', label: 'Carrito', icono: '🛒', roles: ['asociado'], badge: () => this.carritoCantidad || null },
        { id: 'mis-pedidos', label: 'Mis pedidos', icono: '🧾', roles: ['asociado'] },
        { id: 'pedidos', label: 'Pedidos del día', icono: '📋', roles: ['consejo','administracion','tesoreria','sindicatura','docente','tecnica'], badge: () => this.contarPedidos('pendiente') || null },
        { id: 'productos', label: 'Productos y stock', icono: '📦', roles: ['administracion','consejo','tesoreria','sindicatura','docente'] },
        { id: 'caja', label: 'Libro diario', icono: '💰', roles: ['tesoreria','consejo','sindicatura','docente','administracion'] },
        { id: 'novedades', label: 'Novedades', icono: '📢', roles: ['asociado','consejo','administracion','tesoreria','comunicacion','tecnica','sindicatura','docente'] },
        { id: 'asociados', label: 'Asociados', icono: '👥', roles: ['consejo','tesoreria','sindicatura','docente'] },
        { id: 'actas', label: 'Actas', icono: '📄', roles: ['asociado','consejo','administracion','tesoreria','comunicacion','tecnica','sindicatura','docente'] },
        { id: 'tablero', label: 'Tablero KPI', icono: '📊', roles: ['consejo','tesoreria','administracion','sindicatura','docente','comunicacion','tecnica','asociado'] },
        { id: 'usuarios', label: 'Usuarios y roles', icono: '🔐', roles: ['consejo'] },
        { id: 'ayuda', label: 'Sobre el sistema', icono: 'ℹ️', roles: ['asociado','consejo','administracion','tesoreria','comunicacion','tecnica','sindicatura','docente'] },
      ]
      const rol = this.perfil ? this.perfil.rol : ''
      return items.filter(i => i.roles.includes(rol))
    }
  },
  async mounted() {
    const { data: { session } } = await supabase.auth.getSession()
    await this.aplicarSesion(session)
    this.authListener = supabase.auth.onAuthStateChange(async (_event, session) => {
      await this.aplicarSesion(session)
    })
  },
  beforeUnmount() {
    if (this.authListener) this.authListener.data.subscription.unsubscribe()
    this.destruirCharts()
  },
  methods: {
    // ---------- autenticación ----------
    cambiarModoAuth(modo) {
      this.modoAuth = modo
      this.authError = ''
      this.avisoAuth = ''
    },
    async aplicarSesion(session) {
      if (!session) {
        this.sesion = null
        this.perfil = null
        this.perfiles = []
        this.carrito = []
        this.vista = 'inicio'
        return
      }
      this.cargando = true
      try {
        const { data, error } = await supabase
          .from('perfiles')
          .select('*')
          .eq('id', session.user.id)
          .single()
        if (error) throw error
        this.perfil = data
        this.sesion = {
          userId: session.user.id,
          email: session.user.email,
          rol: data.rol,
          nombre: data.nombre || (session.user.user_metadata && session.user.user_metadata.nombre) || session.user.email,
          asociadoId: data.asociado_id
        }
        await this.cargarTodo()
        if (this.perfil.rol === 'consejo') await this.cargarPerfiles()
      } catch (e) {
        console.error(e)
        this.errorGlobal = 'Sesión iniciada pero no se pudo cargar tu perfil. Verificá que ejecutaste el script SQL.'
      } finally {
        this.cargando = false
      }
    },
    async ingresar() {
      this.authError = ''
      this.avisoAuth = ''
      if (!this.authForm.email.trim() || !this.authForm.password) {
        this.authError = 'Ingresá correo y contraseña.'
        return
      }
      this.cargando = true
      try {
        const { data, error } = await supabase.auth.signInWithPassword({
          email: this.authForm.email.trim(),
          password: this.authForm.password
        })
        if (error) throw error
        await this.aplicarSesion(data.session)
        this.toast('Sesión iniciada como ' + this.rolLabel(this.sesion.rol) + '.', 'ok')
      } catch (e) {
        this.authError = e.message || 'No se pudo iniciar sesión.'
      } finally {
        this.cargando = false
      }
    },
    async registrarse() {
      this.authError = ''
      this.avisoAuth = ''
      if (!this.authForm.nombre.trim() || !this.authForm.curso.trim()) {
        this.authError = 'Completá nombre y curso.'
        return
      }
      if (!this.authForm.email.trim() || this.authForm.password.length < 6) {
        this.authError = 'Ingresá un correo válido y una contraseña de al menos 6 caracteres.'
        return
      }
      this.cargando = true
      try {
        // URL de redirección compatible con localhost y GitHub Pages (/KioscoCoop/)
        const emailRedirectTo = new URL(import.meta.env.BASE_URL, window.location.origin).href
        const { data, error } = await supabase.auth.signUp({
          email: this.authForm.email.trim(),
          password: this.authForm.password,
          options: {
            emailRedirectTo,
            data: { nombre: this.authForm.nombre.trim(), curso: this.authForm.curso.trim() }
          }
        })
        if (error) throw error
        if (data.session) {
          await this.aplicarSesion(data.session)
          this.toast('Cuenta creada. Ya sos asociado/a.', 'ok')
        } else {
          this.avisoAuth = 'Cuenta creada. Revisá tu correo para confirmar la dirección antes de ingresar.'
          this.modoAuth = 'login'
        }
      } catch (e) {
        this.authError = e.message || 'No se pudo crear la cuenta.'
      } finally {
        this.cargando = false
      }
    },
    async cerrarSesion() {
      await supabase.auth.signOut()
      this.authForm.password = ''
      this.toast('Sesión cerrada.', 'info')
    },

    // ---------- carga de datos ----------
    async cargarTodo() {
      this.cargando = true
      this.errorGlobal = ''
      try {
        await Promise.all([
          this.cargarAsociados(),
          this.cargarProductos(),
          this.cargarPedidos(),
          this.cargarMovimientos(),
          this.cargarNovedades(),
          this.cargarActas(),
        ])
      } catch (e) {
        console.error(e)
        this.errorGlobal = 'No se pudieron cargar los datos. Revisá que ejecutaste el script SQL y los permisos RLS.'
      } finally {
        this.cargando = false
      }
    },
    async cargarPerfiles() {
      const { data, error } = await supabase.from('perfiles').select('*')
      if (error) throw error
      this.perfiles = data || []
    },
    async cambiarRolPerfil(per, nuevoRol) {
      if (nuevoRol === per.rol) return
      this.guardando = true
      try {
        const { error } = await supabase.rpc('asignar_rol', { p_usuario_id: per.id, p_rol: nuevoRol, p_asociado_id: null })
        if (error) throw error
        per.rol = nuevoRol
        if (per.id === this.sesion.userId) {
          this.perfil.rol = nuevoRol
          this.sesion.rol = nuevoRol
        }
        this.toast('Rol actualizado: ' + this.rolLabel(nuevoRol), 'ok')
      } catch (e) {
        console.error(e)
        this.toast(e.message || 'No se pudo cambiar el rol.', 'error')
        await this.cargarPerfiles()
      } finally {
        this.guardando = false
      }
    },
    async cargarAsociados() {
      const { data, error } = await supabase.from('asociados').select('*').order('nombre')
      if (error) throw error
      this.asociados = data || []
    },
    async cargarProductos() {
      const { data, error } = await supabase.from('productos').select('*').order('nombre')
      if (error) throw error
      this.productos = data || []
    },
    async cargarPedidos() {
      const { data, error } = await supabase.from('pedidos').select('*, pedido_items(producto_id, cantidad, precio_unitario)').order('fecha', { ascending: false })
      if (error) throw error
      this.pedidos = (data || []).map(p => ({ ...p, items: p.pedido_items || [] }))
    },
    async cargarMovimientos() {
      const { data, error } = await supabase.from('movimientos').select('*').order('fecha', { ascending: false })
      if (error) throw error
      this.movimientos = data || []
    },
    async cargarNovedades() {
      const { data, error } = await supabase.from('novedades').select('*').order('fecha', { ascending: false })
      if (error) throw error
      this.novedades = data || []
    },
    async cargarActas() {
      const { data, error } = await supabase.from('actas').select('*').order('fecha', { ascending: false })
      if (error) throw error
      this.actas = data || []
    },
    // ---------- sesión / nav ----------
    rolLabel(rol) {
      const map = { asociado: 'Asociado/a', consejo: 'Consejo de Administración', administracion: 'Comisión de Administración', tesoreria: 'Tesorería', comunicacion: 'Comisión de Comunicación', tecnica: 'Comisión Técnica', sindicatura: 'Sindicatura (consulta)', docente: 'Docente guía / Directivo' }
      return map[rol] || rol
    },
    navegar(v) {
      this.vista = v
      this.menuAbierto = false
      if (v === 'tablero') this.$nextTick(() => this.renderCharts())
      window.scrollTo({ top: 0, behavior: 'smooth' })
    },
    puede(vista) { return this.menuVisible.some(i => i.id === vista) },
    puedeOperar(recurso) {
      if (!this.perfil) return false
      const r = this.perfil.rol
      if (r === 'sindicatura' || r === 'docente' || r === 'tecnica') return false
      const permisos = {
        pedidos: ['consejo', 'administracion', 'asociado'],
        productos: ['consejo', 'administracion'],
        caja: ['consejo', 'tesoreria'],
        novedades: ['consejo', 'comunicacion'],
        asociados: ['consejo'],
        actas: ['consejo'],
        carrito: ['asociado']
      }
      return (permisos[recurso] || []).includes(r)
    },

    // ---------- utilidades ----------
    productoPorId(id) { return this.productos.find(p => p.id === id) || { nombre: 'Producto', emoji: '📦', precio: 0 } },
    nombreAsociado(id) { const a = this.asociados.find(x => x.id === id); return a ? a.nombre : 'Asociado' },
    formatearFecha(iso) {
      if (!iso) return '-'
      const s = String(iso).slice(0, 10)
      const [y, m, d] = s.split('-')
      if (!y || !m || !d) return s
      return `${d}/${m}/${y}`
    },
    formatearFechaHora(iso) {
      if (!iso) return '-'
      const d = new Date(iso)
      if (isNaN(d.getTime())) return this.formatearFecha(iso)
      return d.toLocaleString('es-AR', { day: '2-digit', month: '2-digit', year: 'numeric', hour: '2-digit', minute: '2-digit' })
    },
    estadoLabel(e) {
      return ({ pendiente: 'Pendiente', preparacion: 'En preparación', listo: 'Listo', entregado: 'Entregado', cancelado: 'Cancelado' })[e] || e
    },
    stockClase(p) {
      if (p.stock <= 0) return 'none'
      if (p.stock <= p.stock_minimo) return 'low'
      return 'ok'
    },
    stockTexto(p) {
      if (p.stock <= 0) return 'Sin stock'
      if (p.stock <= p.stock_minimo) return 'Stock bajo'
      return 'Disponible'
    },
    contarPedidos(estado) { return this.pedidos.filter(p => p.estado === estado).length },
    resumenItems(p) { return (p.items || []).map(i => `${this.productoPorId(i.producto_id).nombre} x${i.cantidad}`).join(', ') },
    toast(msg, tipo = 'info') {
      const id = uid('t')
      this.toasts.push({ id, msg, tipo })
      setTimeout(() => { this.toasts = this.toasts.filter(t => t.id !== id) }, 3200)
    },
    pedirConfirmacion({ titulo, mensaje, aceptar = 'Aceptar', peligro = false }) {
      return new Promise(resolve => {
        this.confirmacion = { mostrar: true, titulo, mensaje, aceptar, peligro, resolver: resolve }
      })
    },
    resolverConfirm(val) {
      if (this.confirmacion.resolver) this.confirmacion.resolver(val)
      this.confirmacion = { mostrar: false, titulo: '', mensaje: '', aceptar: 'Aceptar', peligro: false, resolver: null }
    },

    // ---------- carrito / pedidos ----------
    agregarAlCarrito(producto) {
      if (!this.puedeOperar('carrito')) return this.toast('Ingresá como asociado para hacer un pedido.', 'error')
      if (producto.stock <= 0) return this.toast('No hay stock de este producto.', 'error')
      const item = this.carrito.find(i => i.productoId === producto.id)
      const cantidadActual = item ? item.cantidad : 0
      if (cantidadActual + 1 > producto.stock) return this.toast('No hay más stock disponible.', 'error')
      if (item) item.cantidad += 1
      else this.carrito.push({ productoId: producto.id, cantidad: 1 })
      this.toast(`${producto.nombre} agregado al carrito.`, 'ok')
    },
    cambiarCantidad(productoId, delta) {
      const item = this.carrito.find(i => i.productoId === productoId)
      if (!item) return
      const nueva = item.cantidad + delta
      if (nueva <= 0) { this.quitarDelCarrito(productoId); return }
      const prod = this.productoPorId(productoId)
      if (nueva > prod.stock) return this.toast('No hay más stock disponible.', 'error')
      item.cantidad = nueva
    },
    quitarDelCarrito(productoId) {
      this.carrito = this.carrito.filter(i => i.productoId !== productoId)
    },
    async confirmarPedido() {
      this.pedidoError = ''
      if (!this.puedeOperar('carrito')) { this.pedidoError = 'Tenés que ingresar como asociado para confirmar.'; return }
      if (this.carrito.length === 0) { this.pedidoError = 'El carrito está vacío.'; return }
      if (!this.pedidoForm.recreo) { this.pedidoError = 'Elegí un recreo para retirar.'; return }
      for (const item of this.carrito) {
        const p = this.productoPorId(item.productoId)
        if (item.cantidad > p.stock) { this.pedidoError = `No hay stock suficiente de ${p.nombre}.`; return }
        if (item.cantidad < 1) { this.pedidoError = 'La cantidad debe ser mayor a 0.'; return }
      }
      this.guardando = true
      try {
        const payloadItems = this.carrito.map(i => ({ producto_id: i.productoId, cantidad: i.cantidad }))
        const { data, error } = await supabase.rpc('confirmar_pedido', {
          p_asociado_id: null, // el trigger valida el perfil del usuario autenticado
          p_recreo: this.pedidoForm.recreo,
          p_nota: this.pedidoForm.nota.trim(),
          p_items: payloadItems
        })
        if (error) throw error
        // data = { pedido_id, codigo, total }
        const pedido = {
          id: data.pedido_id,
          codigo: data.codigo,
          asociado_id: this.perfil.asociado_id,
          fecha: new Date().toISOString(),
          recreo: this.pedidoForm.recreo,
          estado: 'pendiente',
          total: data.total,
          nota: this.pedidoForm.nota.trim(),
          items: this.carrito.map(i => {
            const p = this.productoPorId(i.productoId)
            return { producto_id: i.productoId, cantidad: i.cantidad, precio_unitario: p.precio }
          })
        }
        this.ultimoPedido = pedido
        this.carrito = []
        this.pedidoForm.nota = ''
        await Promise.all([this.cargarProductos(), this.cargarPedidos()])
        this.toast('Pedido confirmado. Código: ' + pedido.codigo, 'ok')
        this.navegar('confirmacion')
      } catch (e) {
        console.error(e)
        this.pedidoError = e.message || 'No se pudo confirmar el pedido.'
        this.toast('Error al confirmar el pedido.', 'error')
      } finally {
        this.guardando = false
      }
    },
    async cancelarPedido(p) {
      if (p.estado !== 'pendiente') return this.toast('Solo se puede cancelar un pedido pendiente.', 'error')
      const ok = await this.pedirConfirmacion({ titulo: 'Cancelar pedido', mensaje: `¿Cancelar el pedido ${p.codigo}? Se devolverá el stock.`, aceptar: 'Sí, cancelar', peligro: true })
      if (!ok) return
      this.guardando = true
      try {
        const { error } = await supabase.rpc('cancelar_pedido', { p_pedido_id: p.id })
        if (error) throw error
        await Promise.all([this.cargarProductos(), this.cargarPedidos()])
        this.toast('Pedido cancelado.', 'info')
      } catch (e) {
        console.error(e)
        this.toast('No se pudo cancelar el pedido.', 'error')
      } finally {
        this.guardando = false
      }
    },
    async cambiarEstadoPedido(p, estado) {
      if (!this.puedeOperar('pedidos')) return
      const orden = ['pendiente','preparacion','listo','entregado']
      if (!orden.includes(p.estado) || !orden.includes(estado)) return
      this.guardando = true
      try {
        const { error } = await supabase.from('pedidos').update({ estado }).eq('id', p.id)
        if (error) throw error
        p.estado = estado
        this.toast(`Pedido ${p.codigo}: ${this.estadoLabel(estado)}.`, 'ok')
      } catch (e) {
        console.error(e)
        this.toast('No se pudo cambiar el estado.', 'error')
      } finally {
        this.guardando = false
      }
    },
    // ---------- productos ----------
    productoVacio() {
      return { id: null, nombre: '', categoria: 'Frutas', precio: 1000, stock: 0, stock_minimo: 5, emoji: '🥪', descripcion: '' }
    },
    abrirFormProducto(p) {
      this.productoError = ''
      this.productoForm = p ? { ...p } : this.productoVacio()
      this.mostrarFormProducto = true
    },
    cerrarFormProducto() {
      this.mostrarFormProducto = false
      this.productoError = ''
      this.productoForm = this.productoVacio()
    },
    async guardarProducto() {
      this.productoError = ''
      const f = this.productoForm
      if (!f.nombre.trim()) { this.productoError = 'El nombre es obligatorio.'; return }
      if (!f.categoria) { this.productoError = 'Elegí una categoría.'; return }
      if (f.precio === '' || f.precio === null || Number(f.precio) < 1) { this.productoError = 'El precio debe ser mayor a 0.'; return }
      if (f.stock === '' || f.stock === null || Number(f.stock) < 0) { this.productoError = 'El stock no puede ser negativo.'; return }
      if (f.stock_minimo === '' || f.stock_minimo === null || Number(f.stock_minimo) < 0) { this.productoError = 'El stock mínimo no puede ser negativo.'; return }
      const datos = {
        nombre: f.nombre.trim(),
        categoria: f.categoria,
        precio: Math.round(Number(f.precio)),
        stock: Math.round(Number(f.stock)),
        stock_minimo: Math.round(Number(f.stock_minimo)),
        emoji: (f.emoji || '📦').trim() || '📦',
        descripcion: (f.descripcion || '').trim()
      }
      this.guardando = true
      try {
        if (f.id) {
          const { error } = await supabase.from('productos').update(datos).eq('id', f.id)
          if (error) throw error
          this.toast('Producto actualizado.', 'ok')
        } else {
          const { error } = await supabase.from('productos').insert(datos)
          if (error) throw error
          this.toast('Producto agregado.', 'ok')
        }
        await this.cargarProductos()
        this.cerrarFormProducto()
      } catch (e) {
        console.error(e)
        this.productoError = e.message || 'No se pudo guardar el producto.'
      } finally {
        this.guardando = false
      }
    },
    async eliminarProducto(p) {
      const ok = await this.pedirConfirmacion({ titulo: 'Eliminar producto', mensaje: `¿Eliminar "${p.nombre}" del catálogo?`, aceptar: 'Eliminar', peligro: true })
      if (!ok) return
      this.guardando = true
      try {
        const { error } = await supabase.from('productos').delete().eq('id', p.id)
        if (error) throw error
        this.carrito = this.carrito.filter(i => i.productoId !== p.id)
        await this.cargarProductos()
        this.toast('Producto eliminado.', 'info')
      } catch (e) {
        console.error(e)
        this.toast('No se pudo eliminar (puede tener pedidos asociados).', 'error')
      } finally {
        this.guardando = false
      }
    },

    // ---------- movimientos / caja ----------
    async guardarMovimiento() {
      this.movError = ''
      const f = this.movForm
      if (!f.tipo) { this.movError = 'Elegí el tipo de movimiento.'; return }
      if (!f.concepto.trim()) { this.movError = 'El concepto es obligatorio.'; return }
      if (!f.monto || Number(f.monto) <= 0) { this.movError = 'El monto debe ser mayor a 0.'; return }
      if (!f.fecha) { this.movError = 'La fecha es obligatoria.'; return }
      this.guardando = true
      try {
        const { error } = await supabase.from('movimientos').insert({
          fecha: f.fecha,
          tipo: f.tipo,
          concepto: f.concepto.trim(),
          monto: Math.round(Number(f.monto)),
          responsable: this.sesion ? this.sesion.nombre : 'Tesorería'
        })
        if (error) throw error
        await this.cargarMovimientos()
        this.movForm = { tipo: 'ingreso', concepto: '', monto: '', fecha: hoyISO() }
        this.movError = ''
        this.mostrarFormMovimiento = false
        this.toast('Movimiento registrado.', 'ok')
      } catch (e) {
        console.error(e)
        this.movError = e.message || 'No se pudo guardar el movimiento.'
      } finally {
        this.guardando = false
      }
    },

    // ---------- novedades ----------
    async guardarNovedad() {
      this.novedadError = ''
      if (!this.novedadForm.titulo.trim()) { this.novedadError = 'El título es obligatorio.'; return }
      if (!this.novedadForm.texto.trim()) { this.novedadError = 'El mensaje es obligatorio.'; return }
      this.guardando = true
      try {
        const { error } = await supabase.from('novedades').insert({
          fecha: hoyISO(),
          titulo: this.novedadForm.titulo.trim(),
          texto: this.novedadForm.texto.trim(),
          autor: this.sesion ? this.sesion.nombre : 'Comisión de Comunicación'
        })
        if (error) throw error
        await this.cargarNovedades()
        this.novedadForm = { titulo: '', texto: '' }
        this.mostrarFormNovedad = false
        this.toast('Novedad publicada.', 'ok')
      } catch (e) {
        console.error(e)
        this.novedadError = e.message || 'No se pudo publicar.'
      } finally {
        this.guardando = false
      }
    },
    async eliminarNovedad(n) {
      const ok = await this.pedirConfirmacion({ titulo: 'Eliminar novedad', mensaje: `¿Eliminar "${n.titulo}"?`, aceptar: 'Eliminar', peligro: true })
      if (!ok) return
      try {
        const { error } = await supabase.from('novedades').delete().eq('id', n.id)
        if (error) throw error
        await this.cargarNovedades()
        this.toast('Novedad eliminada.', 'info')
      } catch (e) {
        console.error(e)
        this.toast('No se pudo eliminar.', 'error')
      }
    },

    // ---------- asociados ----------
    abrirFormAsociado(a) {
      this.asociadoError = ''
      this.asociadoForm = a ? { ...a } : { id: null, nombre: '', curso: '', estado: 'activo', fecha_alta: hoyISO() }
      this.mostrarFormAsociado = true
    },
    async guardarAsociado() {
      this.asociadoError = ''
      const f = this.asociadoForm
      if (!f.nombre.trim()) { this.asociadoError = 'El nombre es obligatorio.'; return }
      if (!f.curso.trim()) { this.asociadoError = 'El curso es obligatorio.'; return }
      this.guardando = true
      try {
        if (f.id) {
          const { error } = await supabase.from('asociados').update({ nombre: f.nombre.trim(), curso: f.curso.trim(), estado: f.estado }).eq('id', f.id)
          if (error) throw error
          this.toast('Asociado actualizado.', 'ok')
        } else {
          const { error } = await supabase.from('asociados').insert({ nombre: f.nombre.trim(), curso: f.curso.trim(), estado: f.estado, fecha_alta: f.fecha_alta || hoyISO() })
          if (error) throw error
          this.toast('Asociado registrado.', 'ok')
        }
        await this.cargarAsociados()
        this.mostrarFormAsociado = false
      } catch (e) {
        console.error(e)
        this.asociadoError = e.message || 'No se pudo guardar.'
      } finally {
        this.guardando = false
      }
    },

    // ---------- actas ----------
    async guardarActa() {
      this.actaError = ''
      const f = this.actaForm
      if (!f.fecha) { this.actaError = 'La fecha es obligatoria.'; return }
      if (!f.tema.trim()) { this.actaError = 'El tema/decisiones es obligatorio.'; return }
      if (!f.asistentes.trim()) { this.actaError = 'Indicá los asistentes o firmas.'; return }
      this.guardando = true
      try {
        const { error } = await supabase.from('actas').insert({ fecha: f.fecha, tipo: f.tipo, tema: f.tema.trim(), asistentes: f.asistentes.trim() })
        if (error) throw error
        await this.cargarActas()
        this.actaForm = { fecha: hoyISO(), tipo: 'Asamblea', tema: '', asistentes: '' }
        this.mostrarFormActa = false
        this.toast('Acta registrada.', 'ok')
      } catch (e) {
        console.error(e)
        this.actaError = e.message || 'No se pudo guardar el acta.'
      } finally {
        this.guardando = false
      }
    },
    // ---------- charts ----------
    destruirCharts() {
      Object.values(this.charts).forEach(ch => { try { ch.destroy() } catch (e) {} })
      this.charts = {}
    },
    renderCharts() {
      this.destruirCharts()
      const baseFont = { family: "'Nunito', sans-serif" }
      const gridColor = '#e8eeea'
      const tickColor = '#6a7a70'

      const ctxPedidos = this.$refs.chartPedidos
      if (ctxPedidos) {
        this.charts.pedidos = new Chart(ctxPedidos, {
          type: 'line',
          data: {
            labels: ['Sem 1', 'Sem 2', 'Sem 3', 'Sem 4', 'Sem 5', 'Sem 6'],
            datasets: [{
              label: 'Pedidos',
              data: [18, 24, 31, 29, 38, 45],
              borderColor: '#2f7d57',
              backgroundColor: 'rgba(47,125,87,0.10)',
              fill: true,
              tension: 0.35,
              pointRadius: 4,
              pointBackgroundColor: '#2f7d57',
              borderWidth: 3
            }]
          },
          options: {
            responsive: true, maintainAspectRatio: false,
            plugins: { legend: { display: false } },
            scales: {
              x: { ticks: { color: tickColor, font: baseFont }, grid: { display: false } },
              y: { beginAtZero: true, ticks: { color: tickColor, font: baseFont, stepSize: 10 }, grid: { color: gridColor } }
            }
          }
        })
      }

      const ctxProductos = this.$refs.chartProductos
      if (ctxProductos) {
        this.charts.productos = new Chart(ctxProductos, {
          type: 'bar',
          data: {
            labels: ['Sándwiches', 'Jugos', 'Frutas', 'Yogur/granola', 'Agua', 'Barritas'],
            datasets: [{
              label: 'Unidades vendidas',
              data: [64, 52, 47, 33, 28, 19],
              backgroundColor: ['#4f9b72', '#6fb08c', '#9bc7ad', '#e7c96a', '#8fc6df', '#e7b37a'],
              borderRadius: 8,
              borderSkipped: false
            }]
          },
          options: {
            responsive: true, maintainAspectRatio: false,
            plugins: { legend: { display: false } },
            scales: {
              x: { ticks: { color: tickColor, font: { ...baseFont, size: 11 } }, grid: { display: false } },
              y: { beginAtZero: true, ticks: { color: tickColor, font: baseFont }, grid: { color: gridColor } }
            }
          }
        })
      }

      const ctxBalance = this.$refs.chartBalance
      if (ctxBalance) {
        this.charts.balance = new Chart(ctxBalance, {
          type: 'bar',
          data: {
            labels: ['Marzo', 'Abril', 'Mayo'],
            datasets: [
              { label: 'Ingresos', data: [42800, 31200, 35600], backgroundColor: '#5fa882', borderRadius: 8, borderSkipped: false },
              { label: 'Gastos', data: [17000, 11500, 12800], backgroundColor: '#e7a59a', borderRadius: 8, borderSkipped: false }
            ]
          },
          options: {
            responsive: true, maintainAspectRatio: false,
            plugins: { legend: { position: 'bottom', labels: { color: '#4f5f55', font: baseFont, boxWidth: 14, padding: 16 } } },
            scales: {
              x: { ticks: { color: tickColor, font: baseFont }, grid: { display: false } },
              y: { beginAtZero: true, ticks: { color: tickColor, font: baseFont, callback: (v) => '$ ' + Number(v).toLocaleString('es-AR') }, grid: { color: gridColor } }
            }
          }
        })
      }
    }
  },
  watch: {
    vista(v) {
      if (v === 'tablero') this.$nextTick(() => this.renderCharts())
    }
  }
}
</script>
