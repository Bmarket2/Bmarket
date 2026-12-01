class Product {
  final String id, name, price, image, category, description;
  final int stock;
  final String? storeId;

  const Product({
    required this.id,
    required this.name,
    required this.price,
    required this.image,
    required this.category,
    required this.description,
    this.stock = 10,
    this.storeId,
  });
}
const demoProducts = <Product>[
 Product(id:'p1',name:'Earphone TWS Bluetooth',price:'Rp 249.000',image:'https://images.unsplash.com/photo-1606220945770-b5b6c2c55bf1?w=700',category:'Elektronik',description:'Earphone nirkabel untuk aktivitas harian.'),
 Product(id:'p2',name:'Smartwatch Sport',price:'Rp 89.000',image:'https://images.unsplash.com/photo-1523275335684-37898b6baf30?w=700',category:'Elektronik',description:'Jam pintar dengan desain sporty.'),
 Product(id:'p3',name:'Termos Stainless 500ml',price:'Rp 159.000',image:'https://images.unsplash.com/photo-1602143407151-7111542de6e8?w=700',category:'Rumah',description:'Botol minum stainless untuk perjalanan.'),
 Product(id:'p4',name:'Tas Wanita Casual',price:'Rp 179.000',image:'https://images.unsplash.com/photo-1584917865442-de89df76afd3?w=700',category:'Fashion',description:'Tas harian dengan desain minimalis.'),
 Product(id:'p5',name:'Sepatu Sneakers',price:'Rp 299.000',image:'https://images.unsplash.com/photo-1542291026-7eec264c27ff?w=700',category:'Fashion',description:'Sneakers nyaman untuk kegiatan sehari-hari.'),
 Product(id:'p6',name:'Perawatan Wajah',price:'Rp 75.000',image:'https://images.unsplash.com/photo-1608248543803-ba4f8c70ae0b?w=700',category:'Kecantikan',description:'Produk perawatan wajah pilihan.'),
];
