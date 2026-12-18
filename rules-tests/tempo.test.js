import { before, after, test } from 'node:test';
import { readFileSync } from 'node:fs';
import { initializeTestEnvironment, assertSucceeds, assertFails } from '@firebase/rules-unit-testing';
import { doc, getDoc, getDocs, collection, setDoc, updateDoc, deleteDoc, writeBatch, serverTimestamp, Timestamp } from 'firebase/firestore';
let env;
const n = 'empresa-a';
const ahora = Date.now();
const perfil = (negocioId, rol, extra={}) => ({ negocioId, rol, estado: 'activo', debeCambiarPassword: false, ...extra });
const path = (db, ...p) => doc(db, ...p);
before(async () => {
  if (!process.env.FIRESTORE_EMULATOR_HOST) throw Error('Ejecuta con firebase emulators:exec; nunca contra producción.');
  env = await initializeTestEnvironment({ projectId: 'demo-tempo', firestore: { rules: readFileSync(new URL('../firestore.rules', import.meta.url), 'utf8') } });
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async ctx => {
    const db = ctx.firestore();
    await Promise.all([
      setDoc(path(db, 'usuarios','admin'), perfil(n,'administrador')),
      setDoc(path(db, 'usuarios','empleado'), perfil(n,'empleado')),
      setDoc(path(db, 'usuarios','otro'), perfil(n,'empleado')),
      setDoc(path(db, 'usuarios','externo'), perfil('empresa-b','empleado')),
      setDoc(path(db, 'usuarios','admin-externo'), perfil('empresa-b','administrador')),
      setDoc(path(db, 'usuarios','bloqueado'), perfil(n,'empleado',{estado:'inactivo'})),
      setDoc(path(db, 'negocios',n), {administradorId:'admin', configuracion:{descansoHabilitado:true}}),
      setDoc(path(db, 'negocios',n,'empleadosPrivado','empleado'), {correo:'demo@example.invalid'}),
      setDoc(path(db, 'negocios',n,'turnos','t1'), {empleadoId:'empleado', estado:'publicado', fechaInicio:Timestamp.fromMillis(ahora-1000),duracionHoras:6,version:1}),
      setDoc(path(db, 'negocios',n,'turnos','t2'), {empleadoId:'otro', estado:'borrador', fechaInicio:Timestamp.fromMillis(ahora),duracionHoras:6,version:1})
    ]);
  });
});
after(async () => { if (env) await env.cleanup(); });
const db = uid => env.authenticatedContext(uid).firestore();
test('aislamiento por negocio y cuenta inactiva', async () => {
  await assertSucceeds(getDoc(path(db('empleado'),'negocios',n)));
  await assertFails(getDoc(path(db('externo'),'negocios',n)));
  await assertFails(getDoc(path(db('bloqueado'),'negocios',n)));
});
test('datos privados solo titular y administrador; empleado no accede a borradores', async () => {
  await assertSucceeds(getDoc(path(db('empleado'),'negocios',n,'empleadosPrivado','empleado')));
  await assertSucceeds(getDoc(path(db('admin'),'negocios',n,'empleadosPrivado','empleado')));
  await assertFails(getDoc(path(db('otro'),'negocios',n,'empleadosPrivado','empleado')));
  await assertFails(getDoc(path(db('empleado'),'negocios',n,'turnos','t2')));
});
test('no escalar privilegios ni modificar turnos', async () => {
  await assertFails(updateDoc(path(db('empleado'),'usuarios','empleado'), {rol:'administrador'}));
  await assertFails(updateDoc(path(db('empleado'),'negocios',n,'turnos','t1'), {empleadoId:'otro'}));
});
test('marcación propia con timestamp real; otro empleado y duplicado denegados', async () => {
  const entrada = {fechaHoraDispositivo:Timestamp.now(),fechaRecepcionServidor:serverTimestamp(),registradoOffline:false,metodo:'manual',motivoManual:'GPS sin precisión',dentroGeozona:false,biometriaConfirmada:true,sospechosa:false};
  const payload = { empleadoId:'empleado',estado:'en_curso',marcaciones:{entrada},fecha:'2026-12-12',puntual:true,minutosTardanza:0,toleranciaAplicada:5 };
  await assertFails(setDoc(path(db('otro'),'negocios',n,'asistencias','t1'),payload));
  await assertSucceeds(setDoc(path(db('empleado'),'negocios',n,'asistencias','t1'),payload));
  await assertFails(updateDoc(path(db('empleado'),'negocios',n,'asistencias','t1'),{'marcaciones.entrada':entrada}));
});


test('alta inicial: negocio, perfil y auditoría se confirman en el mismo lote; luego admin puede leer y configurar', async () => {
  const uid = 'admin-nuevo';
  const empresa = 'empresa-nueva';
  const d = db(uid);
  const negocio = path(d, 'negocios', empresa);
  const usuario = path(d, 'usuarios', uid);
  const auditoria = path(d, 'negocios', empresa, 'auditoria', 'alta');
  // Se rechaza un alta parcial sin el perfil correspondiente.
  await assertFails(setDoc(negocio, { administradorId: uid, configuracionCompleta: false }));
  const batch = writeBatch(d);
  batch.set(negocio, { administradorId: uid, nombre: 'Demo', configuracionCompleta: false, configuracion: {descansoHabilitado: true} });
  batch.set(usuario, { ...perfil(empresa, 'administrador'), email: 'demo@example.invalid' });
  batch.set(auditoria, { usuarioId: uid, accion: 'registrar_administrador', entidad: 'negocio', entidadId: empresa });
  await assertSucceeds(batch.commit());
  await assertSucceeds(getDoc(usuario));
  await assertSucceeds(getDoc(negocio));
  await assertSucceeds(getDocs(collection(d, 'negocios', empresa, 'solicitudes')));
  await assertSucceeds(updateDoc(negocio, { configuracionCompleta: true }));
  await assertFails(getDoc(path(db('externo'), 'negocios', empresa)));
});

test('alta de empleado: cuenta y ficha juntas; primer acceso obliga cambio de contraseña', async () => {
  const uid = 'alta-prueba';
  const admin = db('admin');
  const u = path(admin, 'usuarios', uid);
  const e = path(admin, 'negocios', n, 'empleados', uid);
  const p = path(admin, 'negocios', n, 'empleadosPrivado', uid);
  const lote = writeBatch(admin);
  lote.set(u, perfil(n,'empleado',{debeCambiarPassword:true, email:'alta@example.invalid'}));
  lote.set(e, {negocioId:n,nombre:'Prueba',estado:'activo',cargo:'Mesero'});
  lote.set(p, {correo:'alta@example.invalid'});
  lote.set(path(admin, 'negocios', n, 'auditoria', 'alta-prueba'), {usuarioId:'admin',accion:'crear_empleado'});
  await assertSucceeds(lote.commit());
  const colaborador = db(uid);
  await assertSucceeds(getDoc(path(colaborador, 'usuarios', uid)));
  await assertFails(getDoc(path(colaborador, 'negocios', n)));
  await assertSucceeds(updateDoc(path(colaborador, 'usuarios', uid), {debeCambiarPassword:false}));
  await assertSucceeds(getDoc(path(colaborador, 'negocios', n)));
  // Authentication por sí sola no autoriza a crear un perfil de empleado.
  await assertFails(setDoc(path(db('sin-perfil'),'usuarios','sin-perfil'),perfil(n,'empleado')));
});

test('inactivar y reactivar: mismo negocio, ambos perfiles, auditoría e historial', async () => {
  const uid = 'estado-prueba';
  await env.withSecurityRulesDisabled(async ctx => {
    const d = ctx.firestore();
    await setDoc(path(d,'usuarios',uid),perfil(n,'empleado'));
    await setDoc(path(d,'negocios',n,'empleados',uid),{estado:'activo',nombre:'Prueba'});
    await setDoc(path(d,'negocios',n,'turnos','estado-prueba'),{empleadoId:uid,estado:'publicado',version:1});
  });
  const administrador = db('admin');
  const colaborador = db(uid);
  await assertFails(updateDoc(path(colaborador,'usuarios',uid),{estado:'inactivo'}));
  await assertFails(updateDoc(path(db('externo'),'usuarios',uid),{estado:'inactivo'}));
  const lote = writeBatch(administrador);
  lote.update(path(administrador,'usuarios',uid),{estado:'inactivo'});
  lote.update(path(administrador,'negocios',n,'empleados',uid),{estado:'inactivo',fechaInactivacion:serverTimestamp()});
  lote.update(path(administrador,'negocios',n,'turnos','estado-prueba'),{estado:'requiere_reasignacion',version:2});
  lote.set(path(administrador,'negocios',n,'auditoria','inactiva-prueba'),{usuarioId:'admin',accion:'inactivar_empleado'});
  await assertSucceeds(lote.commit());
  await assertSucceeds(getDoc(path(colaborador,'usuarios',uid)));
  await assertFails(getDoc(path(colaborador,'negocios',n)));
  await assertFails(updateDoc(path(colaborador,'usuarios',uid),{estado:'activo'}));
  const otro = writeBatch(administrador);
  otro.update(path(administrador,'usuarios',uid),{estado:'activo'});
  otro.update(path(administrador,'negocios',n,'empleados',uid),{estado:'activo'});
  otro.set(path(administrador,'negocios',n,'auditoria','activa-prueba'),{usuarioId:'admin',accion:'reactivar_empleado'});
  await assertSucceeds(otro.commit());
  await assertSucceeds(getDoc(path(colaborador,'negocios',n)));
  const turno = await assertSucceeds(getDoc(path(administrador,'negocios',n,'turnos','estado-prueba')));
  if (turno.data().estado !== 'requiere_reasignacion') throw Error('Reactivar no debe reasignar turnos.');
});


test('las cuatro marcaciones GPS sin biometría; ubicación y transiciones siguen obligatorias', async () => {
  const id = 'entrada-gps';
  await env.withSecurityRulesDisabled(async ctx => {
    await setDoc(path(ctx.firestore(),'negocios',n,'turnos',id),{empleadoId:'empleado',estado:'publicado',fechaInicio:Timestamp.fromMillis(Date.now()-1000),duracionHoras:6,version:1});
  });
  const d = db('empleado'), ref = path(d,'negocios',n,'asistencias',id);
  const marca = (dentro=true) => ({fechaHoraDispositivo:Timestamp.now(),fechaRecepcionServidor:serverTimestamp(),registradoOffline:false,metodo:'ubicacion',latitud:-12,longitud:-77,distanciaMetros:50,dentroGeozona:dentro,biometriaConfirmada:false,sospechosa:false});
  const payload = entrada => ({empleadoId:'empleado',estado:'en_curso',marcaciones:{entrada},fecha:'2026-12-15',puntual:true,minutosTardanza:0,toleranciaAplicada:5});
  await assertFails(setDoc(ref,payload(marca(false))));
  await assertFails(setDoc(path(db('otro'),'negocios',n,'asistencias',id),payload(marca())));
  await assertSucceeds(setDoc(ref,payload(marca())));
  await assertFails(updateDoc(ref,{'marcaciones.entrada':marca()}));
  await assertFails(updateDoc(ref,{'marcaciones.finDescanso':marca(),estado:'en_curso'}));
  await assertFails(updateDoc(ref,{'marcaciones.inicioDescanso':marca(false),estado:'en_descanso'}));
  await assertSucceeds(updateDoc(ref,{'marcaciones.inicioDescanso':marca(),estado:'en_descanso'}));
  await assertFails(updateDoc(ref,{'marcaciones.salida':marca(),estado:'completa'}));
  await assertFails(updateDoc(ref,{'marcaciones.finDescanso':marca(false),estado:'en_curso'}));
  await assertSucceeds(updateDoc(ref,{'marcaciones.finDescanso':marca(),estado:'en_curso'}));
  await assertFails(updateDoc(ref,{'marcaciones.salida':marca(false),estado:'completa'}));
  await assertSucceeds(updateDoc(ref,{'marcaciones.salida':marca(),estado:'completa'}));
  const final = await assertSucceeds(getDoc(ref));
  if (final.data().estado !== 'completa') throw Error('La jornada debe completarse.');
  for (const key of ['entrada','inicioDescanso','finDescanso','salida']) {
    if (final.data().marcaciones[key].biometriaConfirmada !== false) throw Error('La marca no debe inventar biometría.');
  }
});

test('respaldo manual sin biometría en las cuatro marcaciones requiere motivo', async () => {
  const id = 'jornada-manual';
  await env.withSecurityRulesDisabled(async ctx => {
    await setDoc(path(ctx.firestore(),'negocios',n,'turnos',id),{empleadoId:'empleado',estado:'publicado',fechaInicio:Timestamp.fromMillis(Date.now()-1000),duracionHoras:6,version:1});
  });
  const d = db('empleado'), ref = path(d,'negocios',n,'asistencias',id);
  const marca = motivo => ({fechaHoraDispositivo:Timestamp.now(),fechaRecepcionServidor:serverTimestamp(),registradoOffline:false,metodo:'manual',dentroGeozona:false,biometriaConfirmada:false,motivoManual:motivo,sospechosa:false});
  const payload = entrada => ({empleadoId:'empleado',estado:'en_curso',marcaciones:{entrada},fecha:'2026-12-15',puntual:true,minutosTardanza:0,toleranciaAplicada:5});
  await assertFails(setDoc(ref,payload(marca(''))));
  await assertSucceeds(setDoc(ref,payload(marca('Fallo de señal GPS'))));
  for (const [key, estado] of [['inicioDescanso','en_descanso'],['finDescanso','en_curso'],['salida','completa']]) {
    await assertFails(updateDoc(ref,{['marcaciones.'+key]:marca(''),estado}));
    await assertSucceeds(updateDoc(ref,{['marcaciones.'+key]:marca('Fallo de señal GPS'),estado}));
  }
  const final = await assertSucceeds(getDoc(ref));
  if (final.data().estado !== 'completa') throw Error('La jornada manual debe completarse.');
});

test('primera entrada omitida solo por admin: turno correcto y auditoría atómica', async () => {
  const id='omision-prueba';
  await env.withSecurityRulesDisabled(async ctx => {
    await setDoc(path(ctx.firestore(),'negocios',n,'turnos',id),{empleadoId:'empleado',estado:'publicado',fechaInicio:Timestamp.fromMillis(Date.now()-20*60*1000),duracionHoras:6,version:1});
  });
  const marca = () => ({fechaHoraDispositivo:Timestamp.fromMillis(Date.now()-15*60*1000),fechaRecepcionServidor:serverTimestamp(),registradoOffline:false,metodo:'manual',dentroGeozona:false,biometriaConfirmada:false,motivoManual:'Omisión registrada por administrador: prueba',sospechosa:true});
  const payload = () => ({empleadoId:'empleado',estado:'en_curso',fecha:'2026-12-15',marcaciones:{entrada:marca()},puntual:true,minutosTardanza:0,toleranciaAplicada:5});
  const audit = uid => ({usuarioId:uid,accion:'registrar_marcacion_omitida',entidad:'asistencia',entidadId:id,fechaHora:serverTimestamp(),valorNuevo:{tipo:'entrada',motivo:'Prueba'}});
  const registrar = (uid,data=payload(),auditData=audit(uid)) => {
    const d=db(uid), b=writeBatch(d);
    b.set(path(d,'negocios',n,'asistencias',id),data);
    b.set(path(d,'negocios',n,'auditoria','omision_entrada_'+id),auditData);
    return b.commit();
  };
  await assertFails(setDoc(path(db('admin'),'negocios',n,'asistencias',id),payload()));
  await assertFails(registrar('empleado'));
  await assertFails(registrar('admin-externo'));
  await assertFails(registrar('admin',{...payload(),empleadoId:'otro'}));
  await assertFails(registrar('admin',payload(),{...audit('admin'),valorNuevo:{tipo:'entrada',motivo:''}}));
  await assertSucceeds(registrar('admin'));
  const ref = path(db('admin'),'negocios',n,'asistencias',id);
  const snap = await assertSucceeds(getDoc(ref));
  if (snap.data().marcaciones.entrada.biometriaConfirmada !== false) throw Error('No se debe inventar biometría.');
  await assertSucceeds(getDoc(path(db('empleado'),'negocios',n,'asistencias',id)));
  const a = path(db('admin'),'negocios',n,'auditoria','omision_entrada_'+id);
  await assertFails(updateDoc(a,{accion:'alterar'}));
  // Corrección de una marca existente y auditoría, sin alterar la hora original.
  // Cada referencia debe pertenecer a la misma instancia del cliente que el batch.
  const d = db('admin');
  const lote = writeBatch(d);
  lote.update(path(d,'negocios',n,'asistencias',id),{'marcaciones.entrada.correccion':{
    horaOriginal:snap.data().marcaciones.entrada.fechaHoraDispositivo,horaNueva:Timestamp.fromMillis(Date.now()-10*60*1000),motivo:'Hora verificada',corregidoPor:'admin'
  },puntualCorregido:false,minutosTardanzaCorregido:10});
  lote.set(path(d,'negocios',n,'auditoria','corregir-'+id),{usuarioId:'admin',accion:'corregir_marcacion',entidad:'asistencia',entidadId:id,fechaHora:serverTimestamp()});
  await assertSucceeds(lote.commit());
});

test('eliminar feriado solo por admin del negocio, con registro de auditoría', async () => {
  const id='feriado-prueba';
  const d=db('admin');
  const ref=path(d,'negocios',n,'feriados',id);
  await assertSucceeds(setDoc(ref,{negocioId:n,nombre:'Prueba',fecha:'2026-12-25',pagoDoble:true}));
  await assertFails(deleteDoc(path(db('empleado'),'negocios',n,'feriados',id)));
  await assertFails(deleteDoc(path(db('admin-externo'),'negocios',n,'feriados',id)));
  const lote=writeBatch(d);
  lote.delete(ref);
  lote.set(path(d,'negocios',n,'auditoria','eliminar-'+id),{usuarioId:'admin',accion:'eliminar_feriado',entidad:'feriado',entidadId:id,fechaHora:serverTimestamp(),valorNuevo:{nombre:'Prueba',fecha:'2026-12-25',pagoDoble:'true'}});
  await assertSucceeds(lote.commit());
  if ((await getDoc(ref)).exists()) throw Error('El feriado debe desaparecer.');
  if (!(await getDoc(path(d,'negocios',n,'auditoria','eliminar-'+id))).exists()) throw Error('Falta auditoría.');
});


// El nuevo directorio sigue usando exactamente las reglas existentes.
test('directorio público de compañeros accesible solo para miembros activos del mismo negocio', async () => {
  await env.withSecurityRulesDisabled(async ctx => {
    await setDoc(path(ctx.firestore(),'negocios',n,'empleados','otro'),{nombre:'Compañero demo',cargo:'Mesero',estado:'activo',negocioId:n});
  });
  const col = uid => collection(db(uid),'negocios',n,'empleados');
  const lista = await assertSucceeds(getDocs(col('empleado')));
  if (!lista.docs.some(doc => doc.id === 'otro')) throw Error('No aparece el compañero.');
  await assertFails(getDocs(col('externo')));
  await assertFails(getDocs(col('bloqueado')));
  await assertFails(getDoc(path(db('empleado'),'negocios',n,'empleadosPrivado','otro')));
});
