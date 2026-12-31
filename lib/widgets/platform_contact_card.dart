import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../providers/platform_contact_provider.dart';
import 'glass_card.dart';

class PlatformContactCard extends ConsumerWidget {
  const PlatformContactCard({super.key});

  Future<void> _open(BuildContext context, Uri uri) async {
    try {
      if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
    } catch (_) {}
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(
        context.locale.languageCode == 'ar' ? 'تعذّر فتح الرابط.' : 'Could not open the link.',
      )));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ar = context.locale.languageCode == 'ar';
    final brand = ref.watch(platformContactProvider);
    return brand.when(
      loading: () => const SizedBox.shrink(),
      error: (error, stackTrace) => const SizedBox.shrink(),
      data: (p) {
        final address = ar ? p.addressAr : p.addressEn;
        return GlassCard(padding: EdgeInsets.zero, child: Column(
          children: [
            ListTile(title: Text(ar ? p.nameAr : p.nameEn),
              subtitle: Text(ar ? 'التواصل مع المنصة' : 'Platform contact'),
              leading: const Icon(Icons.info_outline_rounded)),
            if (p.website != null) ListTile(
              leading: const Icon(Icons.language), title: Text(ar ? 'الموقع الرسمي' : 'Official website'),
              onTap: () => _open(context, p.website!)),
            if (p.email != null) ListTile(
              leading: const Icon(Icons.mail_outline), title: Text(p.email!),
              onTap: () => _open(context, Uri(scheme: 'mailto', path: p.email!))),
            if (p.phone != null) ListTile(leading: const Icon(Icons.phone_outlined), title: Text(p.phone!, textDirection: TextDirection.ltr)),
            if (address != null) ListTile(leading: const Icon(Icons.location_on_outlined), title: Text(address)),
            if(p.links.isNotEmpty)Padding(
              padding:const EdgeInsets.all(12),
              child:Wrap(alignment:WrapAlignment.center,spacing:8,runSpacing:8,children:[
                for(final link in p.links) Material(
                  color:Colors.transparent,
                  borderRadius:BorderRadius.circular(12),
                  clipBehavior:Clip.antiAlias,
                  child:_SocialLinkButton(url:link.url, label:ar?link.labelAr:link.labelEn,onPressed:()=>_open(context,link.url))),
              ]),
            ),
          ],
        ));
      },
    );
  }
}

class _SocialLinkButton extends StatelessWidget {
  final Uri url;
  final String label;
  final VoidCallback onPressed;
  const _SocialLinkButton({required this.url, required this.label, required this.onPressed});
  @override
  Widget build(BuildContext context) {
    final dark=Theme.of(context).brightness==Brightness.dark;
    final gray=dark?const Color(0xFF9CA3AF):const Color(0xFF6B7280);
    return IconButton(
      tooltip:label,
      style:IconButton.styleFrom(
        minimumSize:const Size(48,48),
        foregroundColor:gray,
        shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(12)),
        side:BorderSide(color:dark?const Color(0xFF6B7280):const Color(0xFF9CA3AF)),
      ),
      onPressed:onPressed,
      icon:_SocialIcon(url:url,color:gray),
    );
  }
}

class _SocialIcon extends StatelessWidget {
  final Uri url;
  final Color color;
  const _SocialIcon({required this.url,required this.color});
  @override
  Widget build(BuildContext context) {
    final host=url.host.toLowerCase();
    bool matches(String domain)=>host==domain||host.endsWith('.$domain');
    String? artwork;
    if(matches('youtube.com')||matches('youtu.be')){
      artwork='<path d="M23.5 6.2A3 3 0 0 0 21.4 4C19.5 3.5 12 3.5 12 3.5S4.5 3.5 2.6 4A3 3 0 0 0 .5 6.2C0 8.1 0 12 0 12s0 3.9.5 5.8A3 3 0 0 0 2.6 20c1.9.5 9.4.5 9.4.5s7.5 0 9.4-.5a3 3 0 0 0 2.1-2.2c.5-1.9.5-5.8.5-5.8s0-3.9-.5-5.8ZM9.5 15.6V8.4l6.3 3.6z" fill-rule="evenodd"/>';
    }else if(matches('facebook.com')||matches('fb.com')){
      artwork='<path d="M14 24V14h3.4l.5-4H14V7.5c0-1.2.4-2 2-2h2V2a23 23 0 0 0-3-.2C11.6 1.8 9.5 4 9.5 7.5V10H6v4h3.5v10z"/>';
    }else if(matches('instagram.com')){
      artwork='<rect x="2" y="2" width="20" height="20" rx="6" fill="none" stroke="black" stroke-width="2"/><circle cx="12" cy="12" r="4" fill="none" stroke="black" stroke-width="2"/><circle cx="18" cy="6" r="1.2"/>';
    }else if(matches('tiktok.com')){
      artwork='<path d="M14 2h3c.3 2 1.7 3.7 4 4v3c-1.5 0-2.9-.5-4-1.4V16a6 6 0 1 1-6-6h1v3h-1a3 3 0 1 0 3 3V2Z"/>';
    }else if(matches('x.com')||matches('twitter.com')){
      artwork='<path d="M18.244 2.25h3.308l-7.227 8.26 8.502 11.24H16.17l-5.214-6.817L4.99 21.75H1.68l7.73-8.835L1.254 2.25h6.914l4.713 6.231zm-1.161 17.52h1.833L7.084 4.126H5.117z"/>';
    }else if(matches('linkedin.com')){
      artwork='<path d="M2 8h4v14H2zM4 1a2.5 2.5 0 1 0 0 5 2.5 2.5 0 0 0 0-5zM9 8h4v2c1-2 3-2.5 5-2.5 4 0 4 3 4 6v8.5h-4v-8c0-2-1-3-2.5-3S13 12 13 14v8H9z"/>';
    }else if(matches('pinterest.com')){
      artwork='<path d="M12 2C6.5 2 2 6.5 2 12c0 4 2.4 7.5 5.8 9-.1-.8-.2-2 0-2.9l1.2-5s-.3-.6-.3-1.6c0-1.5.9-2.6 2-2.6.9 0 1.4.7 1.4 1.5 0 .9-.6 2.3-.9 3.6-.3 1.1.6 2 1.7 2 2 0 3.6-2.1 3.6-5.2 0-2.7-1.9-4.6-4.7-4.6-3.2 0-5.1 2.4-5.1 4.9 0 1 .4 2 .8 2.6.1.1.1.2.1.3-.1.3-.3 1.2-.3 1.4 0 .2-.2.3-.4.2-1.5-.7-2.4-2.9-2.4-4.7 0-3.8 2.8-7.3 8-7.3 4.2 0 7.5 3 7.5 7 0 4.2-2.6 7.5-6.3 7.5-1.2 0-2.4-.6-2.8-1.4l-.8 2.9c-.3 1.1-1 2.4-1.5 3.3 1.1.3 2.3.5 3.5.5 5.5 0 10-4.5 10-10S17.5 2 12 2z"/>';
    }else if(matches('reddit.com')){
      artwork='<circle cx="12" cy="12" r="10" fill="none" stroke="black" stroke-width="2"/><circle cx="8.5" cy="11" r="1.5"/><circle cx="15.5" cy="11" r="1.5"/><path d="M8 15c1.5 2 6.5 2 8 0" fill="none" stroke="black" stroke-width="2" stroke-linecap="round"/>';
    }else if(matches('quora.com')){
      artwork='<path d="M12 2a10 10 0 1 0 0 20 10 10 0 0 0 0-20zm0 3a7 7 0 0 1 5.5 11.3l-2-2A4.5 4.5 0 1 0 12 16.5c.8 0 1.6-.2 2.2-.5l1.4 1.4A7 7 0 1 1 12 5z"/>';
    }else if(matches('medium.com')){
      artwork='<circle cx="10" cy="12" r="6" fill="none" stroke="black" stroke-width="2"/><circle cx="18" cy="12" r="4" fill="none" stroke="black" stroke-width="2"/>';
    }else if(matches('snapchat.com')){
      artwork='<path d="M12 2c-4 0-7 3-7 7 0 2 .5 3.5 1.5 5-1 0-2 .5-2.5 1.5-.3.6-.2 1.5.5 1.8.5.2 1.2.3 2 .3.3 1.5 1 2.5 2 3.2.5.4 1 .6 1.5.6s1-.2 1.5-.6c1-.7 1.7-1.7 2-3.2.8 0 1.5-.1 2-.3.7-.3.8-1.2.5-1.8-.5-1-1.5-1.5-2.5-1.5 1-1.5 1.5-3 1.5-5 0-4-3-7-7-7z"/>';
    }else if(matches('threads.net')||matches('threads.com')){
      artwork='<path d="M12 2a10 10 0 0 0-7 17l-1 3 3-1a10 10 0 1 0 5-19zm3 14c-1 1-2.5 1.5-4 1.5-2.5 0-4.5-1.5-4.5-4s2-4 4.5-4c1.5 0 2.5.5 3 1.5v-1c0-1.5-1-2.5-2.5-2.5-1 0-2 .5-2.5 1" fill="none" stroke="black" stroke-width="2" stroke-linecap="round"/>';
    }else if(matches('whatsapp.com')){
      artwork='<path d="M17.472 14.382c-.297-.149-1.758-.867-2.03-.967-.273-.099-.471-.148-.67.15-.197.297-.767.966-.94 1.164-.173.199-.347.223-.644.075-.297-.15-1.255-.463-2.39-1.475-.883-.788-1.48-1.761-1.653-2.059-.173-.297-.018-.458.13-.606.134-.133.298-.347.446-.52.149-.174.198-.298.298-.497.099-.198.05-.371-.025-.52-.075-.149-.669-1.612-.916-2.207-.242-.579-.487-.5-.669-.51-.173-.008-.371-.01-.57-.01-.198 0-.52.074-.792.372-.272.297-1.04 1.016-1.04 2.479 0 1.462 1.065 2.875 1.213 3.074.149.198 2.096 3.2 5.077 4.487.709.306 1.262.489 1.694.625.712.227 1.36.195 1.871.118.571-.085 1.758-.719 2.006-1.413.248-.694.248-1.289.173-1.413-.074-.124-.272-.198-.57-.347m-5.421 7.403h-.004a9.87 9.87 0 0 1-5.031-1.378l-.361-.214-3.741.982.998-3.648-.235-.374a9.86 9.86 0 0 1-1.51-5.26c.001-5.45 4.436-9.884 9.888-9.884 2.64 0 5.122 1.03 6.988 2.898a9.825 9.825 0 0 1 2.893 6.994c-.003 5.45-4.437 9.884-9.885 9.884m8.413-18.297A11.815 11.815 0 0 0 12.05 0C5.495 0 .16 5.335.157 11.892c0 2.096.547 4.142 1.588 5.945L.057 24l6.305-1.654a11.882 11.882 0 0 0 5.683 1.448h.005c6.554 0 11.89-5.335 11.893-11.893a11.821 11.821 0 0 0-3.48-8.413z"/>';
    }
    if(artwork==null)return Icon(Icons.open_in_new,color:color);
    return SvgPicture.string('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24">$artwork</svg>',width:24,height:24,colorFilter:ColorFilter.mode(color,BlendMode.srcIn));
  }
}
